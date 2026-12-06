function pt = anchorPoint(ctx, k, name)
% ANCHORPOINT  tex の \pointhere{name} で記録した位置を返す ([x y]、ページ比率)
%
%   pt = slc.anchorPoint(ctx, k, "fig1")
%
%   スライド k の位置を優先し、なければ同じ名前の最初の位置を使う。見つからなければ [NaN NaN]。

pt = [NaN NaN];
if ~isfield(ctx, "anchors") || isempty(ctx.anchors), return; end
A = ctx.anchors;
i = find(A.page == k & A.name == name, 1);
if isempty(i), i = find(A.name == name, 1); end
if ~isempty(i), pt = [A.x(i), A.y(i)]; end
end
