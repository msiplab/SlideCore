function s = normText(s)
% NORMTEXT  照合用に文字を正規化する (1 文字 → 1 文字の変換なので位置は変わらない)
%
%   全角英数記号 → 半角、全角空白 → 半角空白、英字 → 小文字。string 配列は要素ごとに処理する

s = string(s);
for k = 1:numel(s)
    c = char(s(k));
    full = c >= char(65281) & c <= char(65374);     % ！〜～
    c(full) = char(c(full) - 65248);
    c(c == char(12288)) = ' ';
    s(k) = lower(string(c));
end
end
