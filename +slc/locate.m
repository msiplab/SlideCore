function [pt, src, box] = locate(ctx, k, keyword)
% LOCATE  スライド k 上のキーワードの位置を探す (PDF の文字情報 → OCR の順)
%
%   [pt, src, box] = slc.locate(ctx, k, "ウェーブレット変換")
%
%   pt  : [x y] (ページに対する比率)。見つからなければ [NaN NaN]
%   src : "pdf" / "ocr" / "" (見つからない)
%   box : キーワードの外接矩形 [x0 y0 x1 y1] (ページに対する比率。輪や下線の大きさに使う)

pt = [NaN NaN]; src = ""; box = nan(1, 4);
if ~isempty(ctx.pages) && k <= numel(ctx.pages)
    [pt, box] = slc.findKeyword(ctx.pages(k).words, keyword, find(ctx.boiler{k}));
    if ~isnan(pt(1)), src = "pdf"; return; end
end
if ctx.useOcr && k <= numel(ctx.imgs) && isfile(ctx.imgs(k))
    [pt, box] = slc.findKeyword(slc.ocrSlide(ctx, k), keyword);
    if ~isnan(pt(1)), src = "ocr"; end
end
end
