function [title, body] = slideText(ctx, k)
% SLIDETEXT  スライド k のタイトルと本文の行を取り出す (ヘッダー・フッターは除く)
%
%   [title, body] = slc.slideText(ctx, k)    % ctx は slc.pointerContext の結果
%
%   PDF の文字情報があればそれを使い、なければ OCR の結果を使う。
%   タイトルは、ページ上部 30% にある行のうち文字が最も大きい行。

title = ""; body = strings(0, 1);
L = table();
if ~isempty(ctx.pages) && k <= numel(ctx.pages) && height(ctx.pages(k).lines) > 0
    L = ctx.pages(k).lines(~ctx.boiler{k}, :);
elseif ctx.useOcr && k <= numel(ctx.imgs)
    W = slc.ocrSlide(ctx, k);
    if height(W) > 0
        g = findgroups(W.line);
        L = table(splitapply(@(t) slc.joinWords(t), W.text, g), ...
            splitapply(@min, W.y0, g), splitapply(@max, W.y1, g), ...
            VariableNames=["text", "y0", "y1"]);
        L.height = L.y1 - L.y0;
    end
end
if isempty(L) || height(L) == 0, return; end
L = L(strlength(strtrim(L.text)) > 0, :);
top = find(L.y0 < 0.3);
if ~isempty(top)
    [~, i] = max(L.height(top));
    title = strtrim(L.text(top(i)));
    L(top(i), :) = [];
end
body = strtrim(L.text);
end
