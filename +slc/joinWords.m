function s = joinWords(words)
% JOINWORDS  語を 1 行の文字列につなぐ (英数字どうしの間だけ空白を入れる)
%
%   slc.joinWords(["JPEG", "と", "JPEG2000"])   % → "JPEGとJPEG2000"
%   slc.joinWords(["Basic", "Motion"])          % → "Basic Motion"

words = string(words(:))';
s = "";
for k = 1:numel(words)
    w = words(k);
    if strlength(w) == 0, continue; end
    if strlength(s) > 0 && isAscii(extractAfter(s, strlength(s) - 1)) && isAscii(extractBefore(w, 2))
        s = s + " ";
    end
    s = s + w;
end
end

function tf = isAscii(c)
tf = all(char(c) < 128) && ~isempty(regexp(c, '[A-Za-z0-9]', 'once'));
end
