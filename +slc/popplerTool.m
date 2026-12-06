function exe = popplerTool(cfg, name)
% POPPLERTOOL  Poppler のツール (pdftotext・pdfdetach など) のパスを、pdftotext の設定から求める
%
%   exe = slc.popplerTool(cfg, "pdftotext")
%   exe = slc.popplerTool(cfg, "pdfdetach")
%
%   cfg.pdftotext がフルパスなら、同じフォルダの name.exe。
%   名前だけ ("pdftotext") なら、PATH 上の pdftotext のうち Poppler 版 (-bbox-layout に対応) を探し、
%   そのフォルダの name.exe を使う。PATH に Xpdf 版 (Git for Windows に付いてくる pdftotext 4.00 など。
%   語の位置を出せない) が先にあっても、Poppler 版を選ぶため。見つからなければ name (PATH から探す)。

p = string(cfg.pdftotext);
[folder, ~, ext] = fileparts(p);
if strlength(folder) == 0
    folder = popplerFolder(p);
    ext = ".exe";
end
if strlength(folder) > 0 && isfile(fullfile(folder, name + ext))
    exe = string(fullfile(folder, name + ext));
else
    exe = string(name);
end
end

function folder = popplerFolder(name)
% PATH 上の name のうち、-bbox-layout に対応したもののフォルダ (PATH ごとに覚えておく)
persistent cache
key = string(getenv("PATH")) + "|" + name;
if isempty(cache), cache = dictionary(string.empty, string.empty); end
if isKey(cache, key), folder = cache(key); return; end
folder = "";
if ispc, cmd = "where " + name; else, cmd = "which -a " + name; end
[st, out] = system(cmd);
if st == 0
    for c = strip(splitlines(string(out)))'
        if strlength(c) == 0 || ~isfile(c), continue; end
        [~, h] = system(sprintf('"%s" -h', c));
        if contains(h, "-bbox-layout")
            folder = string(fileparts(c));
            break
        end
    end
end
cache(key) = folder;
end
