function d = userKeysDir()
% USERKEYSDIR  署名の鍵を置くフォルダ (同期されない場所。リポジトリ・共有フォルダの外)
%
%   d = slc.userKeysDir()
%   Windows: %LOCALAPPDATA%\slc\keys、ほか: ~/.local/share/slc/keys。環境変数 SLC_KEYS_DIR があればそこ (テスト用)。
%   アプリの［署名…］の［鍵を作る…］がここに鍵の組を作る (slc.signKeys)。秘密の鍵は人に渡さない。

e = string(getenv("SLC_KEYS_DIR"));
if strlength(e) > 0
    d = e;
elseif ispc
    d = fullfile(string(getenv("LOCALAPPDATA")), "slc", "keys");
else
    d = fullfile(string(getenv("HOME")), ".local", "share", "slc", "keys");
end
end
