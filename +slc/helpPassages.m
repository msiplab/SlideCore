function P = helpPassages(question, S, n, maxChars)
% HELPPASSAGES  質問に近いマニュアルの段落を選ぶ (ヘルプ・アシストが AI に渡し、答えの下に見せる。0.10.2)
%
%   P = slc.helpPassages("吹き込んだ声で読ませるには？", S(hit))        % 近い順に 3 個まで、合わせて 2400 字まで
%   P = slc.helpPassages(question, S(hit), n, maxChars)
%   S : slc.helpIndex の節 (slc.helpSearch で選んだもの)。P : 同じ形の struct 配列 (title = 節の見出し, text = 段落)
%   節を段落 (空行の切れ目) に分け、箇条書きは 1 項目ずつ (続きの行も含めて)、表は見出しの行を付けて 1 行ずつに分けてから、
%   slc.helpSearch と同じ点の付け方で選ぶ。節を丸ごと渡すと 8,000 字を超え、小さなモデル (gemma3:4b) が正しい段落を
%   拾えずに関係のない設定を答えた (Windows の確かめ、2026-10-24) ため。点の付かない (関係の無い) 段落は入れない。

arguments
    question (1,1) string
    S struct
    n (1,1) double = 3
    maxChars (1,1) double = 2400
end
P = struct("title", {}, "text", {}, "chars", {});
for s = S(:)'
    b = blocks(s.text);
    for j = 1:numel(b)
        P(end+1) = struct("title", s.title, "text", b(j), "chars", strlength(b(j))); %#ok<AGROW>
    end
end
if isempty(P), return; end
hit = slc.helpSearch(question, P, numel(P));
keep = zeros(1, 0); total = 0;
for i = hit
    if numel(keep) >= n, break; end
    if ~isempty(keep) && total + P(i).chars > maxChars, continue; end
    keep(end+1) = i; total = total + P(i).chars; %#ok<AGROW>
end
P = P(keep);
end

function B = blocks(t)
% 段落 → 箇条書きの項目 / 表の行 (見出しの行付き) に分ける
B = strings(0, 1);
for para = split(string(t), string(newline) + newline)'
    L = splitlines(strtrim(para));
    L = L(strlength(strtrim(L)) > 0);
    if isempty(L), continue; end
    if all(startsWith(strtrim(L), "|"))                    % 表: 見出しの行 (と区切りの行) を各行に付ける
        head = L(1); rows = L(2:end);
        rows = rows(~startsWith(strtrim(rows), "|-") & ~startsWith(strtrim(rows), "| -") & ~startsWith(strtrim(rows), "|:"));
        if isempty(rows), B(end+1, 1) = head; else, B = [B; head + newline + rows(:)]; end %#ok<AGROW>
        continue
    end
    item = "";
    for l = L'
        if ~isempty(regexp(l, '^\s{0,1}([-*]|\d+\.)\s', 'once'))   % 箇条書きの新しい項目 (1 段目)
            if strlength(item) > 0, B(end+1, 1) = item; end %#ok<AGROW>
            item = l;
        elseif strlength(item) > 0
            item = item + newline + l;                     % 項目の続き (字下げした行)
        else
            item = l;
        end
    end
    if strlength(item) > 0, B(end+1, 1) = item; end %#ok<AGROW>
end
end
