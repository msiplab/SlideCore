function isBoiler = boilerplate(pages)
% BOILERPLATE  ヘッダー・フッター・ページ番号など、本文でない行を判定する
%
%   isBoiler = slc.boilerplate(pages)    % pages は slc.pdfWords の結果
%   isBoiler{k} は pages(k).lines と同じ長さの logical
%
%   次の行を本文でないとみなす。
%     - 数字と記号だけの行 (ページ番号など)
%     - ページの上端・下端 4.5% の帯に収まる行 (セクション名・フッター)
%     - 数字を除いた文字列が全ページの 40% 以上に、ほぼ同じ位置で現れる行 (5 ページ以上のとき)

n = numel(pages);
keys = cell(n, 1);
for k = 1:n
    L = pages(k).lines;
    if isempty(L), keys{k} = strings(0, 1); continue; end
    keys{k} = erase(slc.normText(L.text), digitsPattern | whitespacePattern) ...
        + "@" + string(round(L.y0 * 20));
end
u = unique(vertcat(keys{:}));
pageCount = zeros(numel(u), 1);              % 何ページに現れるか (1 ページ内の重複は 1 回)
for k = 1:n
    [~, ia] = ismember(unique(keys{k}), u);
    pageCount(ia) = pageCount(ia) + 1;
end
frequent = u(pageCount >= max(2, 0.4 * n));

isBoiler = cell(n, 1);
for k = 1:n
    L = pages(k).lines;
    if isempty(L), isBoiler{k} = false(0, 1); continue; end
    symbolsOnly = arrayfun(@(t) ~any(isstrprop(char(t), "alpha")), L.text);
    edge = L.y1 < 0.045 | L.y0 > 0.955;      % 上端・下端の帯 (セクション名やフッター)
    isBoiler{k} = symbolsOnly(:) | edge | (ismember(keys{k}, frequent) & n >= 5);
end
end
