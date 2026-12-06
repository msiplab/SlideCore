function P = readPointerCsv(file)
% READPOINTERCSV  ポインタ指定ファイル (手動モード) を読み込む
%
%   P = slc.readPointerCsv("pointer.csv")
%
%   CSV (UTF-8, 1 行目ヘッダー) の列:
%     slide    … スライド番号 (必須)
%     time     … スライドの開始からの秒 (必須)
%     x, y     … 指す位置 (スライドの左上 0,0 / 右下 1,1)
%     keyword  … x, y が空のとき、スライド上でこの語を探して指す
%     duration … 表示する秒数 (空なら全体設定)
%   x, y, keyword がすべて空の行は「ポインタを消す」。

T = slc.readCsv(file);                                 % readtable は絵文字 (4 バイトの文字) を壊すので自前で読む (0.3.1)
if ~all(ismember(["slide", "time"], string(T.Properties.VariableNames)))
    error(slc.tr("ポインタ指定ファイルには slide と time の列が必要です: %s"), file);
end
num = intersect(["slide", "time", "x", "y", "duration"], string(T.Properties.VariableNames));
for v = num
    T.(v) = str2double(T.(v));
end

n = height(T);
P = table(T.slide, T.time, nan(n, 1), nan(n, 1), strings(n, 1), nan(n, 1), ...
    VariableNames=["slide", "time", "x", "y", "keyword", "duration"]);
for v = ["x", "y", "duration"]
    if ismember(v, num), P.(v) = T.(v); end
end
if ismember("keyword", T.Properties.VariableNames)
    k = T.keyword; k(ismissing(k)) = "";
    P.keyword = strtrim(k);
end
P(isnan(P.slide) | isnan(P.time), :) = [];
end
