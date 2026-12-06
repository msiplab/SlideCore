function a = addAddon(folder)
% ADDADDON  アドオンのフォルダを登録する (3 つのアプリで共通)
%
%   a = slc.addAddon("D:\addons\mylab")    % 登録したアドオン (slc.addons の 1 行)
%
%   slideaddon.json が読めない・id が使えない・同じ id がすでにあるときは登録せずにエラー (slc:addon)。
%   すでに登録してあるフォルダなら、何もせずに返す。

arguments
    folder (1, 1) string
end
folder = string(slc.toAbs(folder));
paths = slc.addonPaths();
if any(paths == folder)
    a = pick(slc.addons(Refresh=true, All=true), folder); return
end
A = slc.addons(Refresh=true, All=true);
probe = local(folder, A);
if ~probe.ok, error("slc:addon", "%s", sprintf(slc.tr("アドオンを登録できません (%s): %s"), folder, probe.problem)); end
slc.addonPaths([paths; folder]);
a = pick(slc.addons(Refresh=true, All=true), folder);
end

function a = pick(A, folder)
a = A(string({A.folder}) == folder);
if isempty(a), error("slc:addon", slc.tr("アドオンが見つかりません: %s"), folder); end
a = a(1);
end

function p = local(folder, A)
% 登録する前に、そのフォルダだけを確かめる (一覧の id と重ならないか)
p = struct(ok=false, problem="");
mf = fullfile(folder, "slideaddon.json");
if ~isfolder(folder), p.problem = slc.tr("フォルダがありません"); return; end
if ~isfile(mf), p.problem = slc.tr("slideaddon.json がありません"); return; end
try
    m = jsondecode(slc.readText(mf));
catch err
    p.problem = sprintf(slc.tr("slideaddon.json を読めません: %s"), err.message); return
end
if ~isfield(m, "id") || isempty(regexp(string(m.id), '^[A-Za-z][A-Za-z0-9_-]*$', "once"))
    p.problem = slc.tr("slideaddon.json の id がないか、使えない文字があります (英字で始まる英数字・-・_)"); return
end
if any(string({A.id}) == string(m.id) & [A.ok])
    p.problem = sprintf(slc.tr("同じ id (%s) のアドオンが先にあります"), string(m.id)); return
end
p.ok = true;
end
