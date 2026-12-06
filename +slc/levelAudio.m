function x = levelAudio(x, fs)
% LEVELAUDIO  話している部分の音量をそろえ、端をフェードする (録音の切り貼り・アフレコで共通)
%
%   x = slc.levelAudio(x, fs)   (0.9.0 で VoicedSlide の s2v.levelAudio を移した。s2v.levelAudio はこれを呼ぶ)
%
%   - 話している部分 (最大の 2% を超える標本) の RMS を -20 dBFS にする。上げるのは 12 dB まで
%   - 両端を 15 ms でフェードする

act = abs(x) > 0.02 * max(abs(x));
r = sqrt(mean(x(act).^2));
if r > 0, x = x * min(10^(12/20), 10^(-20/20) / r); end
n = min(round(0.015 * fs), floor(numel(x) / 2));
if n > 0
    w = linspace(0, 1, n)';
    x(1:n) = x(1:n) .* w; x(end-n+1:end) = x(end-n+1:end) .* flipud(w);
end
end
