function t = markTime(pos, words, nChars, speechSec)
% MARKTIME  テキスト上の位置 pos を読み上げる時刻 (発話開始からの秒) を求める
%
%   t = slc.markTime(pos, words, nChars, speechSec)
%
%   words : slc.synthesize の [文字位置, 秒]。pos 以降で最初の語の時刻を使う
%   語の時刻がない (クラウド音声) 場合は、文字数の比率で推定する。

if ~isempty(words)
    i = find(words(:, 1) >= pos, 1);
    if isempty(i), t = speechSec; else, t = words(i, 2); end
elseif nChars > 0
    t = (pos - 1) / nChars * speechSec;
else
    t = 0;
end
t = min(max(t, 0), speechSec);
end
