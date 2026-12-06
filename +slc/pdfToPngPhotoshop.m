function imgs = pdfToPngPhotoshop(pdfFile, imgDir, width, nPages)
% PDFTOPNGPHOTOSHOP  Photoshop (Windows) を使って PDF の各ページを PNG に変換する
%
%   imgs = slc.pdfToPngPhotoshop("slides.pdf", "out/slides")
%   imgs = slc.pdfToPngPhotoshop("slides.pdf", "out/slides", 1920, 12)
%
%   width  : 出力画像の横幅 (px)。縦はアスペクト比を維持。既定 1920
%   nPages : ページ数。省略時は開けなくなるまで順に処理する
%
%   出力ファイル名は page-1.png, page-2.png, ...
%   実行中は Photoshop を操作しないこと。
%   Photoshop がもともと起動していなかった場合は、変換後 (エラー時も) に終了する。
%   起動済みだった場合は、利用者の作業を妨げないよう開いたままにする。

arguments
    pdfFile string
    imgDir  string
    width   double = 1920
    nPages  double = 999
end

% 絶対パスにそろえる (Photoshop 側は MATLAB の現在フォルダを知らないため)
pdfFile = slc.toAbs(pdfFile);
imgDir  = slc.toAbs(imgDir);
if ~isfile(pdfFile), error(slc.tr("PDF が見つかりません: %s"), pdfFile); end
if ~isfolder(imgDir), mkdir(imgDir); end

% Photoshop 側で実行する JavaScript (ExtendScript)
js = sprintf([ ...
    'app.displayDialogs = DialogModes.NO;' ...
    'var src = new File("%s");' ...
    'var n = 0;' ...
    'for (var i = 1; i <= %d; i++) {' ...
    '  var o = new PDFOpenOptions();' ...
    '  o.usePageNumber = true; o.page = i;' ...
    '  o.resolution = 300;' ...                  % 高解像度で開いてから縮小する
    '  o.mode = OpenDocumentMode.RGB;' ...
    '  o.antiAlias = true;' ...
    '  o.cropPage = CropToType.CROPBOX;' ...
    '  var doc;' ...
    '  try { doc = app.open(src, o); } catch (e) { break; }' ...
    '  doc.flatten();' ...                       % 透明部分を背景で埋める
    '  doc.resizeImage(UnitValue(%d, "px"), undefined, undefined, ResampleMethod.BICUBIC);' ...
    '  doc.saveAs(new File("%s/page-" + i + ".png"), new PNGSaveOptions(), true, Extension.LOWERCASE);' ...
    '  doc.close(SaveOptions.DONOTSAVECHANGES);' ...
    '  n = i;' ...
    '}' ...
    'String(n);'], ...
    replace(pdfFile, "\", "/"), nPages, width, replace(imgDir, "\", "/"));

% Photoshop を起動 (起動済みならそれに接続) して実行
wasRunning = isPhotoshopRunning();
ps  = actxserver('Photoshop.Application');
if ~wasRunning
    c = onCleanup(@() quitPhotoshop(ps));
end
res = ps.DoJavaScript(js);
n   = str2double(string(res));
if isnan(n) || n == 0
    error(slc.tr("Photoshop での変換に失敗しました (戻り値: %s)"), string(res));
end

imgs = fullfile(imgDir, compose("page-%d.png", (1:n)'));
end

function tf = isPhotoshopRunning()
tf = System.Diagnostics.Process.GetProcessesByName("Photoshop").Length > 0;
end

function quitPhotoshop(ps)
% このスクリプトが開いた文書は閉じてあるので、保存の確認なしに終了できる
try
    ps.Quit();
catch
    try
        ps.DoJavaScript('executeAction(charIDToTypeID("quit"), undefined, DialogModes.NO);');
    catch
    end
end
end
