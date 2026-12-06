function text = applyDict(text, D)
% APPLYDICT  読み替え辞書を適用する (音声合成用のテキストにだけ使う)
%
%   t = slc.applyDict("AI の概要", D)   % D.from="AI", D.to="エーアイ" → "エーアイ の概要"
%
%   長い語から先に置き換えるので、「AI」と「AIモデル」の両方があっても長い方が優先される。

if isempty(D) || height(D) == 0, return; end
[~, ord] = sort(strlength(D.from), "descend");
for k = ord'
    text = replace(text, D.from(k), D.to(k));
end
end
