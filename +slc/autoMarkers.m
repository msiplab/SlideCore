function text = autoMarkers(text, lines)
% AUTOMARKERS  セリフとスライドの本文に共通する語を探し、ポインタ指定 [*語] を自動で入れる
%
%   t = slc.autoMarkers("まずウェーブレット変換を復習します。", ["ウェーブレット変換", "まとめ"])
%   % → "まず[*ウェーブレット変換]を復習します。"
%
%   lines : スライドの本文の行 (ヘッダー・フッターを除いたもの)
%   文節 (。！？、で区切る) ごとに、本文の行と最も長く一致する部分を 1 つ選ぶ。
%     - 一致部分が行全体 (15 文字以下) ならそのまま使う
%     - 行の一部なら、ひらがなで区切った中で最も長い部分 (2 文字以上) を使う
%   すでに [*...] を含む文節や、同じスライドで指した語は使わない。
%   英語のセリフ (ほぼ ASCII) は単語を単位に、本文の行と最も長く一致する語の並びを選ぶ
%   (前後の the / of などの機能語は除く)。

arguments
    text string
    lines string
end

lines = slc.normText(lines(strlength(lines) >= 2));
if strlength(text) == 0 || isempty(lines), return; end
if mean(char(text) < 128) > 0.9
    text = englishMarkers(text, lines);
    return
end
parts = string(regexp(text, '[^。！？!?、，,]+[。！？!?、，,]*', 'match'));
used = strings(0, 1);
for i = 1:numel(parts)
    s = parts(i);
    if contains(s, "[*"), continue; end
    ns = char(slc.normText(s));
    best = ""; bestPos = 0;
    for ln = lines'
        [a, b] = longestCommon(ns, char(ln));
        if b < a, continue; end
        if ~(string(ns(a:b)) == ln && b - a < 15)
            [a, b] = termIn(ns, a, b);
        end
        sub = string(ns(a:b));
        if b - a < 1 || all(isstrprop(char(sub), "digit")) || ismember(sub, used), continue; end
        if strlength(sub) > strlength(best)
            best = sub; bestPos = a;
        end
    end
    if bestPos > 0
        c = char(s);
        L = strlength(best);
        parts(i) = string(c(1:bestPos-1)) + "[*" + string(c(bestPos:bestPos+L-1)) + "]" ...
            + string(c(bestPos+L:end));
        used(end+1) = best; %#ok<AGROW>
    end
end
text = join(parts, "");
end

function [a, b] = longestCommon(x, y)
% x と y の最長共通部分文字列の x 上の位置 [a, b] (なければ b < a)
n = numel(x); m = numel(y);
prev = zeros(1, m + 1); bestLen = 0; bestEnd = 0;
for i = 1:n
    cur = zeros(1, m + 1);
    for j = 1:m
        if x(i) == y(j)
            cur(j + 1) = prev(j) + 1;
            if cur(j + 1) > bestLen, bestLen = cur(j + 1); bestEnd = i; end
        end
    end
    prev = cur;
end
a = bestEnd - bestLen + 1; b = bestEnd;
end

function [a, b] = termIn(x, a, b)
% x(a:b) を ひらがな・空白・記号 で区切り、最も長い部分の位置を返す (なければ b < a)
keep = ~(isHiragana(x(a:b)) | ~isstrprop(x(a:b), "alphanum"));
keep(x(a:b) == 'ー') = true;                 % 長音はカタカナ語の一部
d = diff([false, keep, false]);
s = find(d == 1); e = find(d == -1) - 1;
if isempty(s), b = a - 1; return; end
[~, i] = max(e - s);
b = a + e(i) - 1;
a = a + s(i) - 1;
end

function tf = isHiragana(c)
tf = c >= char(12353) & c <= char(12447);
end

function text = englishMarkers(text, lines)
% 英語: 文節 (. ! ? , ; で区切る) ごとに、本文の行と最も長く一致する単語の並びを 1 つ選ぶ
stop = ["a","an","the","of","to","in","on","for","and","or","with","by","is","are","this", ...
    "that","we","our","it","as","at","from","be","will","can","you","its","these","those"];
lineWords = cell(numel(lines), 1);
for j = 1:numel(lines)
    lineWords{j} = lower(string(regexp(lines(j), '[a-z0-9][a-z0-9+\-]*', 'match')));
end
parts = string(regexp(text, '[^.!?,;]+[.!?,;]*', 'match'));
used = strings(0, 1);
for i = 1:numel(parts)
    s = parts(i);
    if contains(s, "[*"), continue; end
    [w, st, en] = regexp(s, '[A-Za-z0-9][A-Za-z0-9+\-]*', 'match', 'start', 'end');
    w = lower(string(w));
    best = [0 0]; bestLen = 0;
    for j = 1:numel(lineWords)
        [a, b] = commonRun(w, lineWords{j});
        while a <= b && ismember(w(a), stop), a = a + 1; end   % 前後の機能語を除く
        while b >= a && ismember(w(b), stop), b = b - 1; end
        if b < a, continue; end
        L = en(b) - st(a) + 1;
        if L >= 3 && L > bestLen && ~ismember(join(w(a:b)), used)
            best = [a b]; bestLen = L;
        end
    end
    if bestLen > 0
        c = char(s);
        p0 = st(best(1)); p1 = en(best(2));
        parts(i) = string(c(1:p0-1)) + "[*" + string(c(p0:p1)) + "]" + string(c(p1+1:end));
        used(end+1) = join(w(best(1):best(2))); %#ok<AGROW>
    end
end
text = join(parts, "");
end

function [a, b] = commonRun(x, y)
% 単語列 x と y の最長共通連続部分の x 上の位置 [a, b] (なければ b < a)
best = 0; bestEnd = 0;
prev = zeros(1, numel(y) + 1);
for i = 1:numel(x)
    cur = zeros(1, numel(y) + 1);
    for j = 1:numel(y)
        if x(i) == y(j)
            cur(j + 1) = prev(j) + 1;
            if cur(j + 1) > best, best = cur(j + 1); bestEnd = i; end
        end
    end
    prev = cur;
end
a = bestEnd - best + 1; b = bestEnd;
end
