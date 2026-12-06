function T = readCsv(file)
% READCSV  CSV (UTF-8、1 行目が列名) を、すべて string の列の table に読む (絵文字など 4 バイトの文字も壊さない)
%
%   T = slc.readCsv("lecture_dict.csv")     % T.Properties.VariableNames は 1 行目のまま (空白も含めて)
%
%   readtable (detectImportOptions) は 4 バイトの UTF-8 の文字 (🗣 など) を落とす・0x1A にするので、slc.readText で読んで自前で分ける。
%   引用符 ("…") の中の , と改行、"" (引用符そのもの) に対応。数の列は呼ぶ側が str2double で直す。
%   区切りは , (Excel の日本語の CSV が ; のことはない想定)。

txt = slc.readText(file);
txt = replace(txt, [char(13) newline, char(13)], newline);
rows = splitCsv(txt);
if isempty(rows), T = table(); return; end
names = strtrim(rows{1});
names(strlength(names) == 0) = "Var" + find(strlength(names) == 0);
n = numel(names);
data = strings(numel(rows) - 1, n);
keep = true(numel(rows) - 1, 1);
for r = 2:numel(rows)
    v = rows{r};
    if all(strlength(strtrim(v)) == 0), keep(r - 1) = false; continue; end
    v(end+1:n) = ""; v = v(1:n);
    data(r - 1, :) = v;
end
data = data(keep, :);
T = table();
for c = 1:n
    T.(names(c)) = data(:, c);
end
end

function rows = splitCsv(txt)
% 1 文字ずつ見て、引用符の中の , と改行は区切らない
rows = {}; fields = strings(1, 0); q = false;
ch = char(txt);
i = 1; n = numel(ch); buf = blanks(0);
while i <= n
    c = ch(i);
    if q
        if c == '"'
            if i < n && ch(i + 1) == '"', buf(end+1) = '"'; i = i + 1; else, q = false; end %#ok<AGROW>
        else
            buf(end+1) = c; %#ok<AGROW>
        end
    else
        switch c
            case '"', q = true;
            case ',', fields(end+1) = string(buf); buf = blanks(0); %#ok<AGROW>
            case newline, fields(end+1) = string(buf); buf = blanks(0); rows{end+1} = fields; fields = strings(1, 0); %#ok<AGROW>
            otherwise, buf(end+1) = c; %#ok<AGROW>
        end
    end
    i = i + 1;
end
if ~isempty(buf) || ~isempty(fields), fields(end+1) = string(buf); rows{end+1} = fields; end
end
