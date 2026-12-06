function S = emptyScript(nSlides)
% EMPTYSCRIPT  空のセリフ table (nSlides 行) を作る
%
%   変数: slide, text (日本語), textEn (英語), rate, padBefore, padAfter
%   rate / padBefore / padAfter の NaN は「全体設定を使う」を表す。

slide     = (1:nSlides)';
text      = strings(nSlides, 1);
textEn    = strings(nSlides, 1);
rate      = nan(nSlides, 1);
padBefore = nan(nSlides, 1);
padAfter  = nan(nSlides, 1);
S = table(slide, text, textEn, rate, padBefore, padAfter);
end
