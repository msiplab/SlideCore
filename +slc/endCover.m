function endCover(cover)
% ENDCOVER  slc.startCover の板を消し、その下で作っておいた画面の部品を見せる
%
%   slc.endCover(cover)
%   … 窓の中の、板以外の Visible="off" の部品 (アプリの uigridlayout) を見せ、描き終えてから板を消す
%     (先に消すと、部品を描いている間に空の窓が見える)。

if isempty(cover) || ~isvalid(cover), return; end
fig = ancestor(cover, "figure");
for c = reshape(fig.Children, 1, [])
    if c ~= cover && isprop(c, "Visible"), c.Visible = "on"; end
end
drawnow;
delete(cover);
end
