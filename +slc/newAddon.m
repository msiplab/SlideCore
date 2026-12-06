function folder = newAddon(id, opts)
% NEWADDON  アドオンのひな形を作る
%
%   folder = slc.newAddon("mylab")                              % 今のフォルダの下に mylab/ を作る
%   folder = slc.newAddon("mylab", Folder="D:\addons", Apps=["AnimatedSlide", "VoicedSlide"], Register=true)
%
%   中身: slideaddon.json・README.md・settings.json と、空の characters/・plugins/・latex/。
%   いらないフォルダは消してよい (あるものだけアプリに足す)。Register=true なら slc.addAddon で登録もする。
%   作り方は SlideCore の ADDONS.md。

arguments
    id (1, 1) string
    opts.Folder (1, 1) string = string(pwd)
    opts.Name (1, 1) string = ""
    opts.Apps (1, :) string = "*"
    opts.Register (1, 1) logical = false
end
if isempty(regexp(id, '^[A-Za-z][A-Za-z0-9_-]*$', "once"))
    error("slc:addon", slc.tr("アドオンの id には、英字で始まる英数字・-・_ を使ってください: %s"), id);
end
folder = string(fullfile(slc.toAbs(opts.Folder), id));
if isfolder(folder), error("slc:addon", slc.tr("フォルダがすでにあります: %s"), folder); end
name = opts.Name; if strlength(name) == 0, name = id; end
mkdir(folder);
for k = ["characters", "plugins", "latex"], mkdir(fullfile(folder, k)); end
m = struct(id=id, name=name, nameEn=name, version="0.1.0", description="", descriptionEn="", ...
    apps={cellstr(opts.Apps)}, minCore=extractBefore(slc.version() + " ", " "));
writeUtf8(fullfile(folder, "slideaddon.json"), jsonencode(m, PrettyPrint=true));
writeUtf8(fullfile(folder, "settings.json"), "{" + newline + "  ""*"": {}" + newline + "}");
readme = [
    "# " + name
    ""
    "VoicedSlide・AnimatedSlide・RefactoredSlide のアドオン (SlideCore の ADDONS.md を参照)。"
    ""
    "- `slideaddon.json` … id・名前・版・使うアプリ (apps)・要る SlideCore の版 (minCore)"
    "- `characters/<id>/` … キャラクター (AnimatedSlide。character.json と parts/)"
    "- `plugins/<id>/` … プラグイン (AnimatedSlide。plugin.json。宣言だけ (preset) か MATLAB のコード (matlab))"
    "- `latex/` … TeX の検索先に足すフォルダ (beamer のテーマ・sty)"
    "- `settings.json` … 設定の値 ({""<アプリ名>"": {""名前"": 値}, ""*"": {…}})"
    ""
    "使うときは、アプリの［アドオン…］で［追加 (フォルダ)…］からこのフォルダを選びます。"
    ];
writeUtf8(fullfile(folder, "README.md"), strjoin(readme, newline) + newline);
if opts.Register, slc.addAddon(folder); end
end

function writeUtf8(f, s)
fid = fopen(f, "w", "n", "UTF-8");
c = onCleanup(@() fclose(fid));
fwrite(fid, unicode2native(char(s), "UTF-8"));
end
