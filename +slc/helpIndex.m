function S = helpIndex(manualFile)
% HELPINDEX  マニュアル (Markdown) を節に分ける (ヘルプ・アシストが質問に近い節を探すため)
%
%   S = slc.helpIndex("MANUAL.md")
%   S : struct 配列 (title = 「章 > 節」の見出し, text = 本文, chars = 文字数)。## と ### で分け、### が無い章は ## ごと
%   本文の長い節 (2500 字を超える) は、段落の切れ目で分けて「(続き)」を付ける (1 つの節で頼む文が長くなりすぎないように)

arguments
    manualFile (1,1) string
end
L = readlines(manualFile, Encoding="UTF-8");
S = struct("title", {}, "text", {}, "chars", {});
h2 = ""; title = ""; buf = strings(0, 1); inCode = false;
for i = 1:numel(L)
    s = L(i);
    if startsWith(strtrim(s), "```"), inCode = ~inCode; end
    if ~inCode && startsWith(s, "## ")
        flush(); h2 = strtrim(extractAfter(s, 3)); title = h2; buf = strings(0, 1); continue
    elseif ~inCode && startsWith(s, "### ")
        flush(); title = h2 + " > " + strtrim(extractAfter(s, 4)); buf = strings(0, 1); continue
    end
    buf(end+1) = s; %#ok<AGROW>
end
flush();

    function flush()
        t = strtrim(join(buf, newline));
        if strlength(title) == 0 || strlength(t) == 0, return; end
        if contains(title, ["目次", "Table of contents"]), return; end
        parts = splitLong(t, 2500);
        for p = 1:numel(parts)
            tt = title; if p > 1, tt = title + " (続き)"; end
            S(end+1) = struct("title", tt, "text", parts(p), "chars", strlength(parts(p))); %#ok<AGROW>
        end
    end
end

function parts = splitLong(t, maxChars)
if strlength(t) <= maxChars, parts = t; return; end
paras = split(t, string(newline) + newline);
parts = strings(0, 1); cur = "";
for p = paras(:)'
    if strlength(cur) > 0 && strlength(cur) + strlength(p) > maxChars
        parts(end+1) = cur; cur = p; %#ok<AGROW>
    elseif strlength(cur) == 0
        cur = p;
    else
        cur = cur + newline + newline + p;
    end
end
if strlength(cur) > 0, parts(end+1) = cur; end
end
