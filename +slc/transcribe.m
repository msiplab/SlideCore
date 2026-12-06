function out = transcribe(media, cfg, outDir)
% TRANSCRIBE  録音を PC の中で文字起こしし、語ごとの時刻付きの文字起こしのファイルを返す
%
%   out = slc.transcribe("lecture.m4a", cfg, "out/transcripts")   % → out/transcripts/lecture.json など
%
%   録音は ffmpeg で 16 kHz モノラルの WAV にしてから渡す。音声もテキストも PC の外に出さない
%   (外部のサービスに送るコマンドを cfg.asrCommand に書かないこと)。
%   cfg.asrEngine ("auto" なら、whisper.cpp → MATLAB の Whisper の順に使えるもの。whisper.cpp が約 58 倍速い):
%     "matlab"         … MATLAB の Whisper (Audio Toolbox の speechClient("whisper")。Deep Learning Toolbox と
%                        サポートパッケージ「Audio Toolbox Interface for SpeechBrain and Torchaudio Libraries」が要る)。
%                        cfg.whisperModelSize (既定 "large")。GPU があれば使う。detectSpeech の話している区間 (20 秒まで) ごとに渡す
%                        (日本語は語の時刻が返らないので、区間の端を時刻にする)
%     "whispercpp"     … whisper.cpp の whisper-cli とモデル (ggml の .bin)。slc.findWhisper で探す (cfg.whisperCpp / cfg.whisperModel)。
%                        -ojf で語 (token) ごとの時刻付きの json を書く。前の文を手がかりにしない (-mc 0) と、話していない所の
%                        文を出さない (-sns)。VAD のモデル (ggml-silero) があれば話している区間だけを渡す (--vad)。これがないと
%                        録音の始めの無音などで同じ文が何十回も続き、その間の講義が失われることがあった (Windows で 20 分)。
%                        スレッドは CPU のコア数 (-t。既定の 4 では、12 コアの CPU で 82.6 分 → 手で 12 にして 54 分)
%     "command"        … cfg.asrCommand。{in} (16 kHz の WAV)、{out} (書き出すファイル。拡張子なし)、
%                        {lang} (言語) を置き換える。{out}.json / .vtt / .srt のどれかを書くこと
%   言語は cfg.asrLang (空なら cfg.audioLang)。同じ録音の文字起こしがあれば作り直さない。

arguments
    media string
    cfg struct
    outDir string
end

if ~isfolder(outDir), mkdir(outDir); end
[~, stem] = fileparts(media);
base = fullfile(outDir, stem);
for e = [".json", ".vtt", ".srt"]
    if isfile(base + e) && dir(base + e).datenum >= dir(media).datenum
        out = base + e; return
    end
end
lang = cfg.audioLang;
if isfield(cfg, "asrLang") && strlength(cfg.asrLang) > 0, lang = cfg.asrLang; end
if cfg.asrEngine == "auto"                       % whisper.cpp (速い) → MATLAB の Whisper
    [exe, model] = slc.findWhisper(cfg);
    if exe ~= "" && model ~= "", cfg.asrEngine = "whispercpp";   % 講義 102 分で 89 秒 (MATLAB の Whisper は 5177 秒)
    elseif slc.hasMatlabWhisper(cfg), cfg.asrEngine = "matlab";
    else, error("slc:transcribe", slc.tr("文字起こしの方法が見つかりません (MATLAB の Whisper のサポートパッケージか whisper.cpp を入れてください)。"));
    end
end
if cfg.asrEngine == "matlab"
    out = base + ".json";
    matlabWhisper(media, cfg, lang, out);
    return
end
wav = base + "_16k.wav";
c = onCleanup(@() deleteIfExists(wav));
[st, msg] = system(sprintf('"%s" -y -loglevel error -i "%s" -vn -ac 1 -ar 16000 -c:a pcm_s16le "%s"', cfg.ffmpeg, media, wav));
if st ~= 0, error("slc:transcribe", slc.tr("録音を WAV にできませんでした (ffmpeg):\n%s"), msg); end

% 文字起こしの結果は画面 (標準出力) にも出るので捨てる。ログやエラーに講義の中身を出さないため
quiet = " > /dev/null"; if ispc, quiet = " > NUL"; end
switch cfg.asrEngine
    case "whispercpp"
        [exe, model, vad] = slc.findWhisper(cfg);
        if exe == "", error("slc:transcribe", slc.tr("whisper.cpp の whisper-cli が見つかりません (設定の「whisper-cli のパス」)。")); end
        if model == "", error("slc:transcribe", slc.tr("whisper.cpp のモデル (ggml-*.bin) が見つかりません (設定の「Whisper のモデル」)。")); end
        opts = sprintf(" -t %d -mc 0 -sns", max(1, feature("numcores")));   % 既定は 4 スレッド (CPU の PC で遅い)
        if vad ~= "", opts = opts + sprintf(' --vad -vm "%s" -vsd 400', vad);
        elseif ~(isfield(cfg, "whisperVad") && string(cfg.whisperVad) == "none"), warning("slc:noVad", slc.tr("whisper.cpp の VAD のモデル (ggml-silero-v6.2.0.bin) がないので、録音全体を渡します。無音の所で同じ文が続くことがあります (models/download-vad-model.sh で入ります)。"));
        end
        cmd = sprintf('"%s" -m "%s" -l %s%s -ojf -np -of "%s" -f "%s"%s', exe, model, lang, opts, base, wav, quiet);
    case "command"
        if strlength(cfg.asrCommand) == 0, error("slc:transcribe", slc.tr("文字起こしのコマンド (asrCommand) が設定されていません。")); end
        cmd = replace(cfg.asrCommand, ["{in}", "{out}", "{lang}"], [wav, base, lang]);
    otherwise
        error("slc:transcribe", slc.tr("未知の文字起こしの方法です: %s"), cfg.asrEngine);
end
[st, msg] = system(cmd);
if st ~= 0, error("slc:transcribe", slc.tr("文字起こしに失敗しました (%s):\n%s"), cfg.asrEngine, tail(msg)); end
out = "";
for e = [".json", ".vtt", ".srt"]
    if isfile(base + e), out = base + e; break; end
end
if out == "", error("slc:transcribe", slc.tr("文字起こしのファイルができませんでした: %s.(json|vtt|srt)"), base); end
end

function t = tail(msg)
% エラーの出力は最後の数行だけにする (whisper の進み具合の表示が長いため。文字起こしの中身は出さない)
L = splitlines(strtrim(string(msg)));
t = join(L(max(1, end - 5):end), newline);
end

function deleteIfExists(f)
if isfile(f), delete(f); end
end

function matlabWhisper(media, cfg, lang, out)
% MATLAB の Whisper で書き起こし、openai-whisper と同じ形の json (segments と words) に書く
names = struct(ja="japanese", en="english");
[ok, python, why] = slc.hasMatlabWhisper(cfg);
if ~ok, error("slc:transcribe", slc.tr("MATLAB の Whisper を使えません: %s"), why); end
usePython(python);
if slc.matlabWhisperModel(getfieldOr(cfg, "whisperModelSize", "large")) == ""   % モデルのファイルを MATLAB のパスに
    error("slc:transcribe", slc.tr("MATLAB の Whisper のモデルがありません (アプリの「文字起こし」でダウンロードできます)。"));
end
client = speechClient("whisper", Language=names.(lang), Segmentation="word", TimeStamps=true, ...
    ModelSize=getfieldOr(cfg, "whisperModelSize", "large"), ExecutionEnvironment=ternary(canUseGPU, "gpu", "cpu"));
[x, fs] = readAudio(media, cfg);
% 話している区間 (detectSpeech) ごとに渡す。日本語は語の時刻が返らないので、区間の端を文の時刻にする
reg = speechRegions(x, fs);
words = struct("word", {}, "start", {}, "end", {});
for r = 1:size(reg, 1)
    seg = x(reg(r, 1):reg(r, 2));
    T = speech2text(seg, fs, Client=client);
    off = (reg(r, 1) - 1) / fs;
    [txt, t0, t1] = wordTable(T, numel(seg) / fs);
    for i = 1:numel(txt)
        if strlength(strtrim(txt(i))) == 0, continue; end
        words(end+1) = struct("word", char(txt(i)), "start", off + t0(i), "end", off + t1(i)); %#ok<AGROW>
    end
end
% 語を文にまとめる (句点か、0.7 秒以上の間で区切る)
segments = struct("start", {}, "end", {}, "text", {}, "words", {});
i = 1;
while i <= numel(words)
    j = i;
    while j < numel(words) && isempty(regexp(words(j).word, '[。？！.?!]$', 'once')) && words(j+1).start - words(j).end < 0.7
        j = j + 1;
    end
    w = words(i:j);
    sep = ""; if all(char(strjoin(string({w.word}), "")) < 128), sep = " "; end
    segments(end+1) = struct("start", w(1).start, "end", w(end).end, "text", char(strjoin(string({w.word}), sep)), "words", {w}); %#ok<AGROW>
    i = j + 1;
end
fid = fopen(out, "w", "n", "UTF-8");
fprintf(fid, "%s", jsonencode(struct(segments=segments)));
fclose(fid);
end

function usePython(python)
% MATLAB の Python (pyenv) を、Whisper の環境にする。別のプロセスで動かす (後で切り替えられるように)
pe = pyenv;
if pe.Executable == python, return; end
if pe.Status == "Loaded"
    if pe.ExecutionMode == "OutOfProcess"
        terminate(pyenv);
    else
        error("slc:transcribe", slc.tr("MATLAB の中で別の Python (%s) を読み込んでいるので、Whisper の Python に切り替えられません。MATLAB を起動し直してから、もう一度「文字起こし」を押してください。"), pe.Executable);
    end
end
pyenv(Version=python, ExecutionMode="OutOfProcess");
end

function reg = speechRegions(x, fs)
% 話している区間 [始まり 終わり] (標本の番号)。0.3 秒より短い間はつなぎ、長い区間は 20 秒までに切る
reg = detectSpeech(x, fs, MergeDistance=round(0.3 * fs));
if isempty(reg), reg = [1 numel(x)]; end
pad = round(0.15 * fs);
reg = [max(1, reg(:, 1) - pad), min(numel(x), reg(:, 2) + pad)];
out = zeros(0, 2); mx = 20 * fs;
for r = 1:size(reg, 1)
    for a = reg(r, 1):mx:reg(r, 2)
        b = min(reg(r, 2), a + mx - 1);
        if b - a > 0.3 * fs, out(end+1, :) = [a b]; end %#ok<AGROW>
    end
end
reg = out;
end

function [txt, t0, t1] = wordTable(T, dur)
% speech2text の表から、語と時刻 (秒) を取り出す。列の名前は版で違うことがあるので、型で見分ける
txt = strings(0, 1); t0 = zeros(0, 1); t1 = zeros(0, 1);
if isstring(T) || ischar(T), T = table(string(T), VariableNames="Transcript"); end
if height(T) == 0, return; end
vars = T.Properties.VariableNames;
tc = find(cellfun(@(v) isstring(T.(v)) || iscellstr(T.(v)), vars), 1);
txt = string(T.(vars{tc}));
ts = [];
for v = vars
    c = T.(v{1});
    if isduration(c), c = seconds(c); end
    if isnumeric(c) && size(c, 2) == 2 && ~any(isnan(c), "all"), ts = double(c); break; end   % 日本語は NaN
end
if isempty(ts)                                   % 時刻がなければ、文字数の比で割り振る
    L = cumsum(strlength(txt)); L0 = [0; L(1:end-1)];
    ts = [L0, L] / max(1, L(end)) * dur;
end
t0 = ts(:, 1); t1 = ts(:, 2);
end

function [x, fs] = readAudio(media, cfg)
% audioread で読めればそれ (Windows は m4a・mp4 も読める)。読めなければ ffmpeg で WAV にする
try
    [x, fs] = audioread(media);
catch
    tmp = string(tempname) + ".wav"; c = onCleanup(@() delete(tmp));
    [st, msg] = system(sprintf('"%s" -y -loglevel error -i "%s" -vn -ac 1 -ar 16000 "%s"', cfg.ffmpeg, media, tmp));
    if st ~= 0, error("slc:transcribe", slc.tr("録音を読めませんでした (audioread も ffmpeg も):\n%s"), msg); end
    [x, fs] = audioread(tmp);
end
x = mean(x, 2);
if fs ~= 16000, x = resample(x, 16000, fs); fs = 16000; end
end

function v = getfieldOr(s, f, d)
v = d; if isfield(s, f) && strlength(string(s.(f))) > 0, v = s.(f); end
end

function v = ternary(c, a, b)
if c, v = a; else, v = b; end
end
