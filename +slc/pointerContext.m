function ctx = pointerContext(cfg, imgs)
% POINTERCONTEXT  ポインタの位置探しに使う情報をまとめる
%
%   ctx = slc.pointerContext(cfg, imgs)
%
%   ctx.pages    : slc.pdfWords の結果 (PDF に文字情報がない・pdftotext がない場合は空)
%   ctx.boiler   : slc.boilerplate の結果 (ヘッダー・フッターの行)
%   ctx.pageSize : 各ページの [幅 高さ] (pt)
%   ctx.imgs     : スライド画像のパス
%   ctx.ocrDir   : OCR 結果のキャッシュ先
%   ctx.manual   : 手動モードのポインタ指定 (slc.readPointerCsv)
%   ctx.anchors  : tex の \pointhere で記録した位置 (slc.readPdfNarration。なければ空)
%   ctx.msgs     : 警告メッセージ

ctx = struct(pages=[], boiler={{}}, pageSize=[], imgs=string(imgs), ...
    ocrDir=string(fullfile(cfg.outDir, "ocr")), useOcr=logical(cfg.useOcr), ...
    W=cfg.width, H=cfg.height, manual=[], anchors=[], msgs=strings(0, 1));
info = pdfinfo(cfg.pdfFile);
ctx.pageSize = info.PageSize(:, 3:4) - info.PageSize(:, 1:2);
try
    ctx.pages = slc.pdfWords(cfg.pdfFile, slc.popplerTool(cfg, "pdftotext"));
    ctx.boiler = slc.boilerplate(ctx.pages);
    if all(arrayfun(@(p) height(p.words) == 0, ctx.pages))
        ctx.msgs(end+1) = slc.tr("PDF に文字情報がありません。位置は OCR で探します。");
    end
catch e
    ctx.msgs(end+1) = slc.tr("PDF の文字情報を取得できません (") + e.message + slc.tr(")。位置は OCR で探します。");
end
% tex の \pointhere で記録した位置 (PDF に添付されていれば)
try
    [~, ctx.anchors] = slc.readPdfNarration(cfg.pdfFile, info.NumPages, slc.popplerTool(cfg, "pdfdetach"));
catch e
    ctx.anchors = [];
    ctx.msgs(end+1) = slc.tr("PDF に添付されたポインタの位置を読めません (") + e.message + ")。";
end
if cfg.pointerMode == "manual"
    if strlength(cfg.pointerFile) == 0 || ~isfile(cfg.pointerFile)
        error(slc.tr("ポインタ指定ファイルがありません: %s"), cfg.pointerFile);
    end
    ctx.manual = slc.readPointerCsv(cfg.pointerFile);
end
end
