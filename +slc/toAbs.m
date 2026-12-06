function p = toAbs(p)
% TOABS  相対パスを現在フォルダ基準の絶対パスにする

p = string(p);
if ~(startsWith(p, regexpPattern("[A-Za-z]:")) || startsWith(p, ["\\", "/"]))
    p = string(fullfile(pwd, p));
end
end
