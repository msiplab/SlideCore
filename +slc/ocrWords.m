function words = ocrWords(img, cb)
% OCRWORDS  スライド画像を文字認識し、slc.pdfWords と同じ形式の語の一覧を返す
%
%   words = slc.ocrWords(imread("slide01.png"), cb)
%
%   cb : slc.contentBox の結果 (スライドが占める範囲)。座標はこの範囲に対する比率で返す
%   Computer Vision Toolbox の ocr (Model="japanese") を、グレースケールと
%   適応二値化 (薄い色の文字向け) の 2 通りで実行し、結果を合わせる。

img = imcrop(img, [cb(1) + 1, cb(2) + 1, cb(3) - 1, cb(4) - 1]);
G = im2gray(img);
B = ~imbinarize(imcomplement(G), "adaptive", Sensitivity=0.5);
variants = {G, B};

words = table(strings(0, 1), zeros(0, 1), zeros(0, 1), zeros(0, 1), zeros(0, 1), zeros(0, 1), ...
    VariableNames=["text", "x0", "y0", "x1", "y1", "line"]);
lineBase = 0;
for v = 1:numel(variants)
    r = ocr(variants{v}, Model="japanese", LayoutAnalysis="block");
    t = string(r.Words);
    bb = double(r.WordBoundingBoxes);
    ok = strlength(strtrim(t)) > 0 & r.WordConfidences > 0.3;
    t = t(ok); bb = bb(ok, :);
    if isempty(t), continue; end
    x0 = (bb(:, 1) - 1) / cb(3); y0 = (bb(:, 2) - 1) / cb(4);
    x1 = x0 + bb(:, 3) / cb(3);   y1 = y0 + bb(:, 4) / cb(4);
    ln = groupLines(y0, y1, x0) + lineBase;
    lineBase = max(ln);
    words = [words; table(t, x0, y0, x1, y1, ln, ...
        VariableNames=["text", "x0", "y0", "x1", "y1", "line"])]; %#ok<AGROW>
end
words = sortrows(words, ["line", "x0"]);
end

function ln = groupLines(y0, y1, x0)
% 縦位置の中心が近い語を同じ行にまとめる
yc = (y0 + y1) / 2;
h = median(y1 - y0);
[~, ord] = sortrows([yc, x0]);
ln = zeros(size(yc));
cur = 1; ref = yc(ord(1));
for i = ord'
    if abs(yc(i) - ref) > 0.6 * h
        cur = cur + 1; ref = yc(i);
    end
    ln(i) = cur;
end
end
