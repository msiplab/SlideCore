function words = ocrSlide(ctx, k)
% OCRSLIDE  スライド k の画像を OCR する (結果は ctx.ocrDir に保存して使い回す)
%
%   words = slc.ocrSlide(ctx, k)   % slc.ocrWords と同じ形式の table

f = fullfile(ctx.ocrDir, sprintf("slide%02d.mat", k));
img = dir(ctx.imgs(k));
if isfile(f)
    c = load(f);
    if c.imgDate == img.datenum, words = c.words; return; end
end
ps = ctx.pageSize(min(k, end), :);
words = slc.ocrWords(imread(ctx.imgs(k)), slc.contentBox(ps(1), ps(2), ctx.W, ctx.H));
if ~isfolder(ctx.ocrDir), mkdir(ctx.ocrDir); end
imgDate = img.datenum;
save(f, "words", "imgDate");
end
