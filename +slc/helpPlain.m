function L = helpPlain(text)
% HELPPLAIN  マニュアルの文を、画面で読みやすい行に直す (ヘルプ・アシストの「検索だけ」と節の本文の表示)
%
%   L = slc.helpPlain(text)     % string の列 (1 行ずつ)
%
%   Markdown の表 (| 作り方 | 地図 | 要るもの |) は、最初の行を見出しとして各行に付けて 1 行ずつにする:
%       ・生成 ("generated") — 地図: 架空のキャンパス / 要るもの: なし
%   区切りの行 (|---|) は出さない。**太字** の印は外す。表でない行はそのまま。
%   AI に渡す文は直さない (表のままのほうが AI は読める)。

arguments
    text string
end
src = splitlines(join(text, newline));
L = strings(0, 1);
head = strings(1, 0);
for i = 1:numel(src)
    s = strtrim(src(i));
    if startsWith(s, "|") && endsWith(s, "|") && strlength(s) > 1
        c = strtrim(split(extractBetween(s, 2, strlength(s) - 1), "|"))';
        if all(c == "" | ~cellfun(@isempty, regexp(cellstr(c), "^:?-{2,}:?$", "once")))
            continue                                          % 区切りの行
        end
        prevIsRow = i > 1 && startsWith(strtrim(src(i-1)), "|");
        if ~prevIsRow, head = c; continue; end                 % 表のひと続きの最初の行は見出し (各行に付ける)。helpPassages の段落は区切りの行が無い
        c = erase(c, "**");
        parts = strings(1, 0);
        for k = 2:numel(c)
            if c(k) == "", continue; end
            if k <= numel(head) && head(k) ~= "", parts(end+1) = erase(head(k), "**") + ": " + c(k); %#ok<AGROW>
            else, parts(end+1) = c(k); end %#ok<AGROW>
        end
        line = "・" + c(1);
        if ~isempty(parts), line = line + " — " + join(parts, " / "); end
        L(end+1, 1) = line; %#ok<AGROW>
    else
        head = strings(1, 0);
        L(end+1, 1) = erase(src(i), "**"); %#ok<AGROW>
    end
end
end
