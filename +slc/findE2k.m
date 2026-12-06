function [python, script] = findE2k()
% FINDE2K  英単語をカタカナの読みにする e2k の Python と、呼び出すスクリプトを探す
%
%   [python, script] = slc.findE2k()
%
%   python : e2k を入れた Python。~/.local/share/slc/e2k/python (Windows: %LOCALAPPDATA%\slc\e2k\python)。
%            無ければ ""（そのときは英単語を今までどおり音声合成に任せる）
%   script : SlideCore の tools/e2k_kana.py
%   入れ方はユーザーマニュアルの「声 (音声合成)」。

python = "";
script = string(fullfile(slc.coreRoot(), "tools", "e2k_kana.py"));
if ispc
    c = fullfile(string(getenv("LOCALAPPDATA")), "slc", "e2k", "python", "Scripts", "python.exe");
else
    c = fullfile(string(getenv("HOME")), ".local", "share", "slc", "e2k", "python", "bin", "python");
end
if isfile(c), python = string(c); end
end
