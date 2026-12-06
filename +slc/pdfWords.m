function pages = pdfWords(pdfFile, pdftotext)
% PDFWORDS  PDF の各ページの語と行を、位置付きで取り出す (Poppler の pdftotext -bbox-layout)
%
%   pages = slc.pdfWords("slides.pdf")
%   pages = slc.pdfWords("slides.pdf", "C:\poppler\bin\pdftotext.exe")
%
%   pages(k).words : table (text, x0, y0, x1, y1, line)。座標はページに対する比率 (0〜1)
%   pages(k).lines : table (text, x0, y0, x1, y1, height)
%   文字情報のない (画像だけの) PDF では words が空になる。

arguments
    pdfFile string
    pdftotext string = "pdftotext"
end

tmp = string(tempname) + ".html";
c = onCleanup(@() deleteIfExists(tmp));
[st, msg] = system(sprintf('"%s" -bbox-layout -enc UTF-8 "%s" "%s"', pdftotext, pdfFile, tmp));
if ~isfile(tmp)
    error(slc.tr("pdftotext の実行に失敗しました (%d):\n%s"), st, msg);
end
html = slc.readText(tmp);

pageTok = regexp(html, '<page width="([\d.]+)" height="([\d.]+)">(.*?)</page>', 'tokens');
pages = repmat(struct(words=table(), lines=table()), numel(pageTok), 1);
for p = 1:numel(pageTok)
    W = str2double(pageTok{p}(1));
    H = str2double(pageTok{p}(2));
    lineTok = regexp(pageTok{p}(3), '<line [^>]*>(.*?)</line>', 'tokens');
    wt = strings(0, 1); wb = zeros(0, 4); wl = zeros(0, 1);
    lt = strings(numel(lineTok), 1); lb = zeros(numel(lineTok), 4);
    for i = 1:numel(lineTok)
        tok = regexp(lineTok{i}(1), ...
            '<word xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">(.*?)</word>', 'tokens');
        tok = vertcat(tok{:});
        if isempty(tok), continue; end
        r = str2double(tok(:, 1:4));
        t = decodeEntities(tok(:, 5));
        % beamer の箇条書きの記号 (▶。AMS の記号フォント) は「I」として出る。ほぼ正方形なので、
        % 幅が高さの半分を超える「I」は記号とみなして除く (ふつうの I の幅は高さの 3 割ほど)
        sym = t == "I" & (r(:, 3) - r(:, 1)) > 0.5 * (r(:, 4) - r(:, 2));
        r = r(~sym, :); t = t(~sym);
        if isempty(t), continue; end
        b = r ./ [W H W H];
        wt = [wt; t]; wb = [wb; b]; wl = [wl; repmat(i, numel(t), 1)]; %#ok<AGROW>
        lt(i) = slc.joinWords(t);
        lb(i, :) = [min(b(:, 1)), min(b(:, 2)), max(b(:, 3)), max(b(:, 4))];
    end
    pages(p).words = table(wt, wb(:, 1), wb(:, 2), wb(:, 3), wb(:, 4), wl, ...
        VariableNames=["text", "x0", "y0", "x1", "y1", "line"]);
    keep = lt ~= "";
    pages(p).lines = table(lt(keep), lb(keep, 1), lb(keep, 2), lb(keep, 3), lb(keep, 4), ...
        lb(keep, 4) - lb(keep, 2), VariableNames=["text", "x0", "y0", "x1", "y1", "height"]);
    % 空行を除いたので words.line を lines の行番号に付け直す
    map = cumsum(keep);
    pages(p).words.line = map(wl);
end
end

function s = decodeEntities(s)
s = replace(s, ["&lt;", "&gt;", "&quot;", "&#39;", "&apos;", "&amp;"], ["<", ">", """", "'", "'", "&"]);
end

function deleteIfExists(f)
if isfile(f), delete(f); end
end
