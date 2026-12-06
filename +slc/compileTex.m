function pdf = compileTex(texFile, latexmk)
% COMPILETEX  tex を latexmk で組版し、できた PDF のパスを返す
%
%   pdf = slc.compileTex("lecture.tex")
%
%   - tex のフォルダに latexmkrc (.latexmkrc) があればその設定で、なければ LuaLaTeX で組版する
%   - このアプリの latex フォルダとアドオンの latex/ を TeX の検索先に加えるので、s2vnarration.sty をコピーしなくてよい
%   - 失敗したらログの最後のエラーを含めてエラーにする

arguments
    texFile string
    latexmk string = "latexmk"
end

texFile = slc.toAbs(texFile);
if ~isfile(texFile), error(slc.tr("tex が見つかりません: %s"), texFile); end
[folder, name] = fileparts(texFile);

styDirs = [string(fullfile(slc.coreRoot(), "latex")); slc.addonDirs("latex")];   % アドオンの latex/ も (slc.addons)
old = getenv("TEXINPUTS");
setenv("TEXINPUTS", strjoin(replace(styDirs, "\", "/") + "//" + pathsep, "") + old);   % 末尾の区切り (; か :) で既定の検索先も残す
c = onCleanup(@() setenv("TEXINPUTS", old));

opts = "-lualatex -interaction=nonstopmode";
if isfile(fullfile(folder, "latexmkrc")) || isfile(fullfile(folder, ".latexmkrc"))
    opts = "";                                     % プロジェクトの設定 (latexmkrc など) に従う
end
cdCmd = "cd";
if ispc, cdCmd = "cd /d"; end                     % cmd はドライブも変える /d が要る (sh にはない)
[st, msg] = system(sprintf('%s "%s" && "%s" %s "%s.tex"', cdCmd, folder, latexmk, opts, name));
pdf = string(fullfile(folder, name + ".pdf"));
if st ~= 0 || ~isfile(pdf)
    lg = fullfile(folder, name + ".log");
    detail = string(msg);
    if isfile(lg)
        e = regexp(fileread(lg), '(?m)^! .*$', 'match');
        if ~isempty(e), detail = strjoin(unique(e, "stable"), newline); end
    end
    error(slc.tr("tex の組版に失敗しました (%s):\n%s"), texFile, detail);
end
end
