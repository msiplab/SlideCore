function d = userAddonsDir()
% USERADDONSDIR  取り込んだアドオンを置くフォルダ (同期されない場所)
%
%   d = slc.userAddonsDir()
%   Windows: %LOCALAPPDATA%\slc\addons、ほか: ~/.local/share/slc/addons。
%   環境変数 SLC_ADDONS_DIR があればそこ (テスト用)。下のフォルダのうち slideaddon.json のあるものは、
%   登録しなくても使われる (slc.addons)。アプリの［アドオン］の［取り込む…］が zip をここに展開する。

e = string(getenv("SLC_ADDONS_DIR"));
if strlength(e) > 0
    d = e;
elseif ispc
    d = fullfile(string(getenv("LOCALAPPDATA")), "slc", "addons");
else
    d = fullfile(string(getenv("HOME")), ".local", "share", "slc", "addons");
end
end
