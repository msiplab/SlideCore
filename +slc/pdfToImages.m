function [imgs, msg] = pdfToImages(pdfFile, imgDir, cfg)
% PDFTOIMAGES  PDF の各ページを cfg.width × cfg.height の PNG にする
%
%   imgs = slc.pdfToImages("slides.pdf", "out/slides", cfg)
%   [imgs, msg] = slc.pdfToImages(...)   % msg: Photoshop から pdftoppm に切り替えたときの理由
%
%   cfg.converter = "photoshop" (Photoshop を COM で操作) または "pdftoppm" (Poppler)。
%   Photoshop で失敗したときは pdftoppm で変換し、その理由を msg に返す。
%   変換後、アスペクト比を保って縮小し、余白を黒で埋めて動画の解像度に揃える。
%   出力ファイル名は slide01.png, slide02.png, ... (変換が終わってから前回の画像と入れ替える)

pdfFile = slc.toAbs(pdfFile);
imgDir  = slc.toAbs(imgDir);
if ~isfile(pdfFile), error(slc.tr("PDF が見つかりません: %s"), pdfFile); end
if ~isfolder(imgDir), mkdir(imgDir); end
msg = "";

nPages = pdfinfo(pdfFile).NumPages;            % Text Analytics Toolbox
rawDir = fullfile(imgDir, "_raw");
if isfolder(rawDir), rmdir(rawDir, "s"); end
mkdir(rawDir);
c = onCleanup(@() rmdir(rawDir, "s"));

switch cfg.converter
    case "photoshop"
        try
            raw = slc.pdfToPngPhotoshop(pdfFile, rawDir, cfg.width, nPages);
        catch e
            msg = slc.tr("Photoshop で変換できなかったため、pdftoppm で変換しました (") + e.message + ")";
            raw = pdftoppm(pdfFile, rawDir, cfg);
        end
    case "pdftoppm"
        raw = pdftoppm(pdfFile, rawDir, cfg);
    otherwise
        error(slc.tr("未知の変換方法です: %s"), cfg.converter);
end

delete(fullfile(imgDir, "slide*.png"));        % 変換できてから前回の残りを消す
imgs = strings(numel(raw), 1);
for k = 1:numel(raw)
    imgs(k) = fullfile(imgDir, sprintf("slide%02d.png", k));
    imwrite(slc.fitImage(imread(raw(k)), cfg.width, cfg.height), imgs(k));
end
end

function raw = pdftoppm(pdfFile, rawDir, cfg)
cmd = sprintf('"%s" -png -scale-to-x %d -scale-to-y -1 "%s" "%s"', ...
    cfg.pdftoppm, cfg.width, pdfFile, fullfile(rawDir, "page"));
[st, msg] = system(cmd);
d = dir(fullfile(rawDir, "page-*.png"));
if isempty(d), error(slc.tr("pdftoppm の実行に失敗しました:\n%s"), msg); end
if st ~= 0, warning("slc:pdftoppm", slc.tr("pdftoppm の警告:\n%s"), msg); end
num = str2double(regexp({d.name}, '\d+', 'match', 'once'));
[~, ord] = sort(num);
raw = string(fullfile({d(ord).folder}, {d(ord).name}))';
end
