function [words, file] = takeWords(takesDir, k, plain, cfg, fs)
% TAKEWORDS  吹き込み (slideNN.wav) を PC の中で文字起こしし、セリフの文字位置ごとの時刻 [文字位置, 秒] にする
%
%   [words, file] = slc.takeWords("<出力先>/takes", k, plain, cfg)
%   [words, file] = slc.takeWords(takesDir, k, plain, cfg, fs)      % fs: slc.takeAudio と同じ (既定 cfg.sampleRate)
%
%   words : slc.synthesize の [文字位置, 秒] と同じ形 (slc.markTime にそのまま渡せる)。時刻は slc.takeAudio が返す音声
%           (前後の無音を切ったもの) の先頭から。文字起こしができない・合わないときは空 (呼ぶ側は文字数の比で推定する)。
%           plain はセリフ (印を除いた文)
%   file  : 文字起こしのファイル (<takesDir>/transcripts/slideNN.json。音声もテキストも PC の外に出さない)
%   文字起こしは、無音を切った音声を <takesDir>/transcripts/slideNN.wav に書いて slc.transcribe に渡す (VAD は使わない:
%   whisper.cpp は VAD を使うと時刻が無音を除いた「詰めた時間」になり、元の音声と合わない)。json が slideNN.wav より
%   新しければ作り直さない。cfg.asrEngine が "auto" のときは whisper.cpp があるときだけ (MATLAB の Whisper は遅い)。
%   合わせ方: 文字起こしの語 (token) を順に、セリフの英数字・かな・漢字だけにした文字列の中で、前の語の後ろから探す。
%   見つかった語の始まりの位置にその語の時刻を置く (同じ語が何度も出ても、順に進むので前後しない)。

arguments
    takesDir string
    k double
    plain string
    cfg struct
    fs double = NaN
end
words = zeros(0, 2); file = "";
f = slc.takeFile(takesDir, k);
if ~isfile(f.wav), return; end
if isnan(fs), fs = cfg.sampleRate; end
tdir = fullfile(takesDir, "transcripts");
json = fullfile(tdir, sprintf("slide%02d.json", k));
if ~(isfile(json) && dir(json).datenum >= dir(f.wav).datenum)      % 作り直すとき
    if isfield(cfg, "asrEngine") && cfg.asrEngine == "auto"
        [exe, model] = slc.findWhisper(cfg);
        if exe == "" || model == "", return; end
    end
    [y, ~, found] = slc.takeAudio(takesDir, k, fs);
    if ~found || isempty(y), return; end
    if ~isfolder(tdir), mkdir(tdir); end
    trimmed = fullfile(tdir, sprintf("slide%02d.wav", k));
    audiowrite(trimmed, y, fs, BitsPerSample=16);
    cfg.whisperVad = "none";
    try
        file = slc.transcribe(trimmed, cfg, tdir);
    catch
        file = ""; return
    end
else
    file = json;
end
try
    T = slc.readTranscript(file);
catch
    file = ""; return
end
if isempty(T.words) || height(T.words) == 0, return; end

% セリフを英数字・かな・漢字だけにし、元の文字位置を覚える
p = char(plain);
keep = isstrprop(p, "alphanum");
norm = lower(p(keep)); orig = find(keep);
if isempty(norm), return; end
cur = 1;
for i = 1:height(T.words)
    w = lower(char(string(T.words.text(i))));
    w = w(isstrprop(w, "alphanum"));
    if isempty(w), continue; end
    j = strfind(norm(cur:end), w);
    if isempty(j), continue; end
    j = cur + j(1) - 1;
    if j - cur > max(8, 2 * strlength(w)) + 6 && i > 1, continue; end   % 飛びすぎ (文字起こしの誤り) は使わない
    words(end+1, :) = [orig(j), max(0, T.words.start(i))]; %#ok<AGROW>
    cur = j + numel(w);
    if cur > numel(norm), break; end
end
if size(words, 1) < 2, words = zeros(0, 2); end
end
