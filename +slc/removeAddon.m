function removeAddon(which)
% REMOVEADDON  アドオンの登録を外す (フォルダは消さない)
%
%   slc.removeAddon("mylab")          % id で
%   slc.removeAddon("D:\addons\mylab")    % フォルダで
%
%   slc.userAddonsDir() の下に取り込んだものは、登録ではないので外せない (フォルダを消す。アプリの画面が確かめてから消す)。

arguments
    which (1, 1) string
end
paths = slc.addonPaths();
A = slc.addons(Refresh=true, All=true);
hit = A(string({A.id}) == which | string({A.folder}) == which);
target = string({hit.folder});
if isempty(target) && any(paths == which), target = which; end
if isempty(target) || ~any(ismember(paths, target))
    error("slc:addon", slc.tr("登録したアドオンにありません: %s"), which);
end
slc.addonPaths(paths(~ismember(paths, target)));
slc.addons(Refresh=true);
end
