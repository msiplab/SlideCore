function [y, words] = synthesize(text, cfg, rate)
% SYNTHESIZE  テキストを音声合成し、cfg.sampleRate のモノラル列ベクトルで返す
%
%   y = slc.synthesize("本日は...", cfg)
%   [y, words] = slc.synthesize("本日は...", cfg, 1.2)   % 話速 1.2 倍
%
%   words : 語ごとの [text 中の文字位置 (1 始まり), 発話開始時刻 (秒)]。
%           windows / winrt エンジンだけが返す (クラウドは空)。話速の変更を反映済み
%
%   cfg.ttsEngine:
%     "windows"   … Windows 標準の音声合成 (.NET System.Speech)。cfg.voice で音声名を指定。
%                   日本語は Haruka (女性) のみ
%     "winrt"     … Windows の新しい音声合成 (WinRT)。PowerShell 経由で呼ぶ (winrtTts.ps1)。
%                   日本語は Ichiro (男性)・Haruka・Ayumi・Sayaka (女性) など。1 回に数秒かかる
%     "microsoft" / "google" … Audio Toolbox の text2speech + speechClient。
%                   speechClient のアドオンと認証情報の設定が必要 (doc speechClient)。
%                   cfg.cloudOptions に setOptions の引数を "名前=値; 名前=値" で書く
%     "command"   … 外部コマンド (macOS の say、Open JTalk、espeak-ng など。Windows 以外でも使える)。
%                   cfg.ttsCommand に、{in} (UTF-8 のテキストファイル) と {out} (書き出す WAV) を含む
%                   コマンドを書く。例: say -v Kyoko --data-format=LEI16@22050 -o "{out}" -f "{in}"
%                   語の時刻は返さない (ポインタの時刻は文字数の比で推定する)
%     "sovits"    … 講義の声に似せる (GPT-SoVITS。tools/sovits_tts.py を slc.findSovits の Python で呼ぶ)。
%                   cfg.sovitsRef (参照音声 3〜10 秒。同じ名前の .txt に話している文)、cfg.sovitsVersion、
%                   cfg.sovitsFlatten (抑揚の倍率)。1 回 15 秒ほど。語の時刻は返さない
%     "sbv2"      … 日本語向けの音声合成 (Style-Bert-VITS2 JP-Extra。tools/sbv2_tts.py を slc.findSbv2 の
%                   Python で呼ぶ)。cfg.sbv2Model (講師の声で学習したモデル .safetensors)、cfg.sbv2Intonation
%                   (抑揚の倍率)、cfg.sbv2Length (話す長さの倍率)。語の時刻は返さない
%     "pyopenjtalk" … 日本語の音声合成 (Open JTalk。tools/openjtalk_tts.py を slc.findPyOpenJTalk の Python で呼ぶ)。
%                   cfg.ojtVoice: "mei" (女性。同梱) / "m001" (男性。HTS Voice「NIT ATR503 M001」)。どちらも CC BY 3.0。語の時刻は返さない
%     "kokoro"    … 英語の音声合成 (Kokoro-82M。tools/kokoro_tts.py を slc.findKokoro の Python で呼ぶ)。
%                   cfg.kokoroVoice (af_heart など)。日本語は読めない (英語のセリフ用)。語の時刻は返さない
%   話速は Audio Toolbox の stretchAudio で変える (ピッチは変わらない)。

arguments
    text string
    cfg  struct
    rate double = 1
end

words = zeros(0, 2);
switch cfg.ttsEngine
    case "windows"
        [y, fs, words] = ttsWindows(text, cfg.voice);
    case "winrt"
        [y, fs, words] = ttsWinRT(text, cfg.voice);
    case {"microsoft", "google"}
        if isfield(cfg, "localOnly") && cfg.localOnly
            error("slc:localOnly", slc.tr("「ローカルだけで処理する」がオンなので、クラウドの音声合成には送りません。"));
        end
        names = struct(microsoft="Microsoft", google="Google");
        client = speechClient(names.(cfg.ttsEngine));
        args = parseOptions(cfg.cloudOptions);
        if ~isempty(args), setOptions(client, args{:}); end
        [y, fs] = text2speech(text, Client=client);
    case "command"
        [y, fs] = ttsCommand(text, cfg.ttsCommand);
    case "sovits"                                  % 講義の声に似せる (GPT-SoVITS。PC の中)
        [y, fs] = ttsCommand(text, sovitsCommand(cfg));
    case "sbv2"                                    % 日本語向けの音声合成 (Style-Bert-VITS2。PC の中)
        [y, fs] = ttsCommand(text, sbv2Command(cfg));
    case "pyopenjtalk"                             % 日本語の音声合成 (Open JTalk。PC の中)
        [y, fs] = ttsCommand(text, ojtCommand(cfg));
    case "kokoro"                                  % 英語の音声合成 (Kokoro。PC の中)
        [y, fs] = ttsCommand(text, kokoroCommand(cfg));
    otherwise
        error(slc.tr("未知の音声合成エンジンです: %s"), cfg.ttsEngine);
end

y = mean(double(y), 2);
if fs ~= cfg.sampleRate
    [p, q] = rat(cfg.sampleRate / fs);
    y = resample(y, p, q);                     % Signal Processing Toolbox
end
if abs(rate - 1) > 1e-6 && ~isempty(y)
    y = stretchAudio(y, rate);                 % Audio Toolbox
    words(:, 2) = words(:, 2) / rate;
end
pk = max(abs(y));
if pk > 0.99, y = y * (0.99 / pk); end         % クリップ防止
end

function cmd = sovitsCommand(cfg)
[root, python, script] = slc.findSovits(cfg);
if root == "", error("slc:sovits", slc.tr("GPT-SoVITS が見つかりません (設定の「GPT-SoVITS の場所」)。")); end
if ~isfile(cfg.sovitsRef), error("slc:sovits", slc.tr("参照音声がありません (設定の「参照音声 (声を似せる元)」): %s"), cfg.sovitsRef); end
cmd = string(sprintf('"%s" "%s" --root "%s" --version %s --ref "%s" --flatten %g --seed 7 --in "{in}" --out "{out}"', ...
    python, script, root, cfg.sovitsVersion, cfg.sovitsRef, cfg.sovitsFlatten));   % string にしてから + でつなぐ
if isfield(cfg, "sovitsModel") && strlength(cfg.sovitsModel) > 0 && isfile(cfg.sovitsModel)   % 講師の声で学習し直したモデル
    cmd = cmd + sprintf(' --sovits "%s"', cfg.sovitsModel);
end
if isfield(cfg, "sovitsGpt") && strlength(cfg.sovitsGpt) > 0 && isfile(cfg.sovitsGpt)
    cmd = cmd + sprintf(' --gpt "%s"', cfg.sovitsGpt);
end
end

function cmd = sbv2Command(cfg)
[root, python, script] = slc.findSbv2(cfg);
if root == "", error("slc:sbv2", slc.tr("Style-Bert-VITS2 が見つかりません (設定の「Style-Bert-VITS2 の場所」)。")); end
if ~isfile(cfg.sbv2Model), error("slc:sbv2", slc.tr("学習したモデルがありません (設定の「Style-Bert-VITS2 のモデル」): %s"), cfg.sbv2Model); end
cmd = string(sprintf('"%s" "%s" --root "%s" --model "%s" --intonation %g --length %g --in "{in}" --out "{out}"', ...
    python, script, root, cfg.sbv2Model, cfg.sbv2Intonation, cfg.sbv2Length));
if isfield(cfg, "sbv2Style") && strlength(cfg.sbv2Style) > 0      % 話し方のスタイル (モデルの style 名。設定の「話し方のスタイル」)
    w = 1; if isfield(cfg, "sbv2StyleWeight"), w = cfg.sbv2StyleWeight; end
    cmd = cmd + sprintf(' --style "%s" --style-weight %g', cfg.sbv2Style, w);
end
end

function cmd = ojtCommand(cfg)
[python, script, voiceFile, why] = slc.findPyOpenJTalk(cfg);
if strlength(why) > 0, error("slc:pyopenjtalk", "%s", why); end
cmd = string(sprintf('"%s" "%s" --in "{in}" --out "{out}"', python, script));
if strlength(voiceFile) > 0, cmd = cmd + sprintf(' --voice "%s"', voiceFile); end
end

function cmd = kokoroCommand(cfg)
[root, python, script, models] = slc.findKokoro(cfg);
if root == "", error("slc:kokoro", slc.tr("Kokoro が見つかりません (設定の「Kokoro の場所」。入れ方はユーザーマニュアルの「声」)。")); end
v = "af_heart"; if isfield(cfg, "kokoroVoice") && strlength(cfg.kokoroVoice) > 0, v = cfg.kokoroVoice; end
cmd = string(sprintf('"%s" "%s" --models "%s" --voice "%s" --in "{in}" --out "{out}"', python, script, models, v));
end

function [y, fs] = ttsCommand(text, cmd)
if ~contains(cmd, "{in}") || ~contains(cmd, "{out}")
    hint = "";
    found = slc.findTtsCommand();
    if found ~= "", hint = newline + slc.tr("この PC で見つかったコマンド: ") + found; end
    error("slc:ttsCommand", slc.tr("音声合成エンジンが「外部コマンド」ですが、設定の［外部コマンド］が空か、") + ...
        slc.tr("{in} (読む文のファイル) と {out} (書き出す WAV) が入っていません。設定タブで直すか、") + ...
        slc.tr("［ヘルプ / 使える機能］→［もう一度確認する］を押すと、見つかったコマンドを入れます。%s"), hint);
end
base = string(tempname);
in = base + ".txt"; out = base + ".wav";
c = onCleanup(@() cellfun(@(f) delete(f), cellstr([in, out(isfile(out))])));
fid = fopen(in, "w", "n", "UTF-8");
fprintf(fid, "%s\n", text);
fclose(fid);
[st, msg] = system(replace(cmd, ["{in}", "{out}"], [in, out]));
if st ~= 0 || ~isfile(out)
    error(slc.tr("外部コマンドで音声を作れませんでした:\n%s"), msg);
end
[y, fs] = audioread(out);
end

function [y, fs, words] = ttsWindows(text, voice)
NET.addAssembly("System.Speech");
s = System.Speech.Synthesis.SpeechSynthesizer;
c1 = onCleanup(@() s.Dispose());
if strlength(voice) > 0, s.SelectVoice(char(voice)); end
tmp = string(tempname) + ".wav";
c2 = onCleanup(@() deleteIfExists(tmp));
words = zeros(0, 2);
lh = addlistener(s, "SpeakProgress", @onProgress);   % 語ごとの発話位置
c3 = onCleanup(@() delete(lh));
% SpeakProgress の AudioPosition は 16 kHz 出力を前提に計算されるため、16 kHz で出力する
% (既定の 22.05 kHz だと時刻が約 1.38 倍にずれる。Haruka の音声は 16 kHz 相当なので音質は同じ)
fmt = System.Speech.AudioFormat.SpeechAudioFormatInfo(16000, ...
    System.Speech.AudioFormat.AudioBitsPerSample.Sixteen, System.Speech.AudioFormat.AudioChannel.Mono);
s.SetOutputToWaveFile(char(tmp), fmt);
s.Speak(char(text));
s.SetOutputToNull();
[y, fs] = audioread(tmp);

    function onProgress(~, e)
        words(end+1, :) = [double(e.CharacterPosition) + 1, e.AudioPosition.TotalSeconds];
    end
end

function [y, fs, words] = ttsWinRT(text, voice)
% テキストは UTF-8 のファイルで渡す (コマンドラインの文字コードと引用符の問題を避けるため)
base = string(tempname);
files = base + [".txt", ".wav", ".tsv"];
c = onCleanup(@() arrayfun(@deleteIfExists, files));
fid = fopen(files(1), "w", "n", "UTF-8"); fprintf(fid, "%s", text); fclose(fid);
ps1 = fullfile(slc.coreRoot(), "+slc", "winrtTts.ps1");
cmd = sprintf('powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%s" -TextFile "%s" -Voice "%s" -Out "%s" -Cues "%s"', ...
    ps1, files(1), voice, files(2), files(3));
[st, msg] = system(cmd);
if st ~= 0 || ~isfile(files(2))
    error(slc.tr("WinRT の音声合成に失敗しました (%d):\n%s"), st, msg);
end
[y, fs] = audioread(files(2));
words = zeros(0, 2);
cues = strip(splitlines(slc.readText(files(3))));
cues(cues == "") = [];
if ~isempty(cues)
    words = str2double(split(cues, char(9), 2));
    words = reshape(words, [], 2);
    words(:, 1) = words(:, 1) + 1;           % 0 始まり → 1 始まり
end
end

function deleteIfExists(f)
if isfile(f), delete(f); end
end

function args = parseOptions(str)
% "VoiceName=ja-JP-NanamiNeural; SpeakingRate=1" → {"VoiceName","ja-JP-NanamiNeural","SpeakingRate",1}
args = {};
for item = strtrim(split(string(str), ";"))'
    if item == "", continue; end
    kv = strtrim(split(item, "="));
    if numel(kv) ~= 2, error(slc.tr("cloudOptions の形式が不正です: %s"), item); end
    v = str2double(kv(2));
    if isnan(v), v = kv(2); end
    args(end+1:end+2) = {kv(1), v};
end
end
