function [pt, box, score] = findKeyword(words, keyword, avoidLines)
% FINDKEYWORD  スライドの語の一覧からキーワードを探し、ポインタを向ける点を返す
%
%   [pt, box, score] = slc.findKeyword(words, "ウェーブレット変換")
%   [pt, box, score] = slc.findKeyword(words, kw, avoidLines)
%
%   words      : table (text, x0, y0, x1, y1, line)。slc.pdfWords / slc.ocrWords の形式
%   avoidLines : 優先度を下げる行番号 (ヘッダー・フッターなど)
%   pt    : [x y] (ページに対する比率)。見つからなければ [NaN NaN]
%   box   : キーワードの外接矩形 [x0 y0 x1 y1]
%   score : 0 (完全一致) 〜 1。あいまい一致は編集距離 / 文字数 (0.34 以下を採用)
%
%   空白・全角半角・大文字小文字の違いは無視する。完全一致がなければ
%   Text Analytics Toolbox の editDistance であいまい一致を試す (OCR の誤認識対策)。

arguments
    words table
    keyword string
    avoidLines double = []
end

pt = [NaN NaN]; box = nan(1, 4); score = Inf;
kw = erase(slc.normText(keyword), whitespacePattern);
L = strlength(kw);
if L == 0 || height(words) == 0, return; end

best = struct(score=Inf, avoid=true, box=nan(1, 4));
for ln = unique(words.line)'
    W = words(words.line == ln, :);
    [str, cx0, cx1, cy0, cy1] = charBoxes(W);
    n = strlength(str);
    if n == 0, continue; end
    cand = zeros(0, 3);                                   % [開始, 終了, スコア]
    idx = strfind(str, kw);
    if ~isempty(idx)
        cand = [idx(:), idx(:) + L - 1, zeros(numel(idx), 1)];
    elseif L >= 3
        for w = max(1, L - 1):min(n, L + 1)
            for s = 1:n - w + 1
                d = editDistance(kw, extractBetween(str, s, s + w - 1)) / L;
                if d <= 0.34, cand(end+1, :) = [s, s + w - 1, d]; end %#ok<AGROW>
            end
        end
    end
    if isempty(cand), continue; end
    [~, i] = min(cand(:, 3));
    c = cand(i, :);
    avoid = ismember(ln, avoidLines);
    b = [min(cx0(c(1):c(2))), min(cy0(c(1):c(2))), max(cx1(c(1):c(2))), max(cy1(c(1):c(2)))];
    better = c(3) < best.score || (c(3) == best.score && best.avoid && ~avoid);
    if better || (best.avoid && ~avoid && c(3) <= best.score + 0.1)
        best = struct(score=c(3), avoid=avoid, box=b);
    end
end
if isfinite(best.score)
    box = best.box;
    score = best.score;
    pt = [(box(1) + box(3)) / 2, box(4) + 0.015];         % 語の中央の少し下を指す (文字に重ねない)
end
end

function [str, cx0, cx1, cy0, cy1] = charBoxes(W)
% 行内の語を空白なしでつなぎ、1 文字ずつの外接矩形を語の幅の比例配分で求める
str = ""; cx0 = []; cx1 = []; cy0 = []; cy1 = [];
for i = 1:height(W)
    t = erase(slc.normText(W.text(i)), whitespacePattern);
    m = strlength(t);
    if m == 0, continue; end
    e = W.x0(i) + (W.x1(i) - W.x0(i)) * (0:m) / m;
    str = str + t;
    cx0 = [cx0, e(1:end-1)]; cx1 = [cx1, e(2:end)]; %#ok<AGROW>
    cy0 = [cy0, repmat(W.y0(i), 1, m)]; cy1 = [cy1, repmat(W.y1(i), 1, m)]; %#ok<AGROW>
end
end
