function [y, clicks, found, offsetSec] = takeAudio(takesDir, k, fs)
% TAKEAUDIO  吹き込んだスライド k の音声を、動画・発表に使える形にして返す (VoicedSlide 1.3.0 の s2v.takeAudio を 0.9.0 で移した)
%
%   [y, clicks, found, offsetSec] = slc.takeAudio("<出力先>/takes", k, fs)
%
%   y      : fs のモノラル列ベクトル (吹き込みがなければ空)
%   clicks : 録音中のクリック [時刻 (y の先頭からの秒), x, y]。切り取った無音の分をずらし、y の範囲に収める
%   found  : 吹き込みがあったか
%   offsetSec : 先頭で切った無音の秒 (元の録音の時刻 → y の時刻に直すときに引く。slc.takeWords に渡す)
%   - 前後の無音を切る (話している区間の 0.15 秒前から 0.25 秒後までを残す)
%   - 音量をそろえる (slc.levelAudio)。元のファイルは変えない

y = zeros(0, 1); clicks = zeros(0, 3); offsetSec = 0;
f = slc.takeFile(takesDir, k);
found = isfile(f.wav);
if ~found, return; end
[x, fsRec] = audioread(f.wav);
x = mean(x, 2);
if fsRec ~= fs, x = resample(x, fs, fsRec); end
if isfile(f.clicks)
    C = readtable(f.clicks);
    if height(C) > 0, clicks = [C.time, C.x, C.y]; end
end

% 話している区間: 20 ms ごとの RMS が、最大の 1/30 (-30 dB) と雑音の下限 (-50 dBFS) を超える区間
hop = round(0.02 * fs);
nF = floor(numel(x) / hop);
if nF == 0, clicks = zeros(0, 3); return; end
r = sqrt(mean(reshape(x(1:nF * hop), hop, nF).^2, 1));
act = find(r > max(max(r) / 30, 10^(-50/20)));
if isempty(act), clicks = zeros(0, 3); return; end
a = max(1, (act(1) - 1) * hop + 1 - round(0.15 * fs));
b = min(numel(x), act(end) * hop + round(0.25 * fs));
offsetSec = (a - 1) / fs;
y = slc.levelAudio(x(a:b), fs);
pk = max(abs(y));
if pk > 0.99, y = y * (0.99 / pk); end
if ~isempty(clicks)
    clicks(:, 1) = min(max(clicks(:, 1) - (a - 1) / fs, 0), numel(y) / fs);   % 話し始めの前のクリックは先頭に
end
end
