function [S, anchors, found, extra] = readPdfNarration(pdfFile, nSlides, pdfdetach)
% READPDFNARRATION  PDF に添付されたセリフ (s2vnarration.sty で tex に書いたもの) を読み込む
%
%   [S, anchors, found] = slc.readPdfNarration("slides.pdf", nSlides)
%   [S, anchors, found] = slc.readPdfNarration("slides.pdf", nSlides, "C:\poppler\bin\pdfdetach.exe")
%
%   S       : slc.emptyScript と同じ table (text = 日本語, textEn = 英語)
%   anchors : \pointhere の位置。table (page, name, x, y)。x, y はページに対する比率 (左上 0,0)
%   found   : PDF にセリフの添付ファイル (s2v-narration.txt) があったか
%   extra   : ja / en 以外の言語の行 (table: page, lang, order, text。slc.parseNarration。AnimatedSlide の "asl" の @ 行など)
%
%   添付ファイルは Poppler の pdfdetach で取り出す。pdfdetach がなければ、組版のときに PDF の横に書かれた
%   <PDF の名前>.s2v (添付と同じ内容) を読む (PDF より古ければ使わない)。同じページのセリフは書いた順につなぐ。
%   \alert{…} などの TeX の記法は slc.texToPlain で取り除く。

arguments
    pdfFile string
    nSlides double
    pdfdetach string = "pdfdetach"
end

S = slc.emptyScript(nSlides);
anchors = table(zeros(0, 1), strings(0, 1), zeros(0, 1), zeros(0, 1), ...
    VariableNames=["page", "name", "x", "y"]);
found = false;
extra = table(zeros(0, 1), strings(0, 1), zeros(0, 1), strings(0, 1), VariableNames=["page", "lang", "order", "text"]);

[st, out] = system(sprintf('"%s" -list "%s"', pdfdetach, pdfFile));
if st ~= 0                                       % pdfdetach がない: 組版のときに PDF の横に書いた .s2v を読む
    [S, anchors, found, extra] = readSidecar(pdfFile, nSlides, S, anchors, extra);
    return
end
idx = regexp(out, '(\d+):\s*s2v-narration\.txt', 'tokens', 'once');
if isempty(idx), return; end
tmp = string(tempname) + ".txt";
c = onCleanup(@() deleteIfExists(tmp));
[st, msg] = system(sprintf('"%s" -save %s -o "%s" "%s"', pdfdetach, idx{1}, tmp, pdfFile));
if st ~= 0 || ~isfile(tmp)
    error(slc.tr("PDF からセリフを取り出せませんでした (pdfdetach):\n%s"), msg);
end
found = true;
[S, anchors, extra] = slc.parseNarration(slc.readText(tmp), nSlides);
end

function [S, anchors, found, extra] = readSidecar(pdfFile, nSlides, S, anchors, extra)
% s2vnarration.sty は添付と同じ内容を <jobname>.s2v にも書く。PDF より古いもの (ほかで組版し直した PDF) は使わない
[p, name] = fileparts(pdfFile);
side = fullfile(p, name + ".s2v");
found = isfile(side) && dir(side).datenum >= dir(pdfFile).datenum - 1 / 1440;
if found
    [S, anchors, extra] = slc.parseNarration(slc.readText(side), nSlides);
end
end

function deleteIfExists(f)
if isfile(f), delete(f); end
end
