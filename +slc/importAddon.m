function a = importAddon(zipFile, opts)
% IMPORTADDON  zip に固めたアドオンを取り込む (slc.userAddonsDir() に展開する)
%
%   a = slc.importAddon("mylab.zip")                 % 取り込んだアドオン (slc.addons の 1 行)
%   a = slc.importAddon("mylab.zip", Replace=true)   % 同じ id を取り込んであれば入れ替える
%
%   zip の中の slideaddon.json は、いちばん上か、1 つだけあるフォルダの直下に置く。
%   登録したフォルダ (slc.addonPaths) と同じ id のものは取り込まない (slc:addon)。

arguments
    zipFile (1, 1) string
    opts.Replace (1, 1) logical = false
end
if ~isfile(zipFile), error("slc:addon", slc.tr("ファイルがありません: %s"), zipFile); end
tmp = string(tempname); mkdir(tmp);
c = onCleanup(@() rmdir(tmp, "s"));
unzip(zipFile, tmp);
src = tmp;
if ~isfile(fullfile(src, "slideaddon.json"))
    d = dir(tmp); d = d([d.isdir] & ~startsWith({d.name}, ".") & ~strcmp({d.name}, "__MACOSX"));
    if isscalar(d), src = string(fullfile(tmp, d.name)); end
end
if ~isfile(fullfile(src, "slideaddon.json")), error("slc:addon", slc.tr("zip の中に slideaddon.json がありません: %s"), zipFile); end
m = jsondecode(slc.readText(fullfile(src, "slideaddon.json")));
if ~isfield(m, "id") || isempty(regexp(string(m.id), '^[A-Za-z][A-Za-z0-9_-]*$', "once"))
    error("slc:addon", slc.tr("slideaddon.json の id がないか、使えない文字があります (英字で始まる英数字・-・_)"));
end
id = string(m.id);
A = slc.addons(Refresh=true, All=true);
dst = string(fullfile(slc.userAddonsDir(), id));
if any(string({A.id}) == id & string({A.folder}) ~= dst & [A.ok])
    error("slc:addon", slc.tr("同じ id (%s) のアドオンが先にあります"), id);
end
if isfolder(dst)
    if ~opts.Replace, error("slc:addonExists", slc.tr("同じアドオンを取り込んであります: %s"), id); end
    rmdir(dst, "s");
end
if ~isfolder(slc.userAddonsDir()), mkdir(slc.userAddonsDir()); end
copyfile(src, dst);
A = slc.addons(Refresh=true, All=true);
a = A(string({A.folder}) == dst);
end
