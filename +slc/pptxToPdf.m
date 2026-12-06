function pdf = pptxToPdf(pptxFile, pdf, anim)
% PPTXTOPDF  PowerPoint を操作して .pptx を PDF に書き出す (アニメーションの段階をページに分けられる)
%
%   pdf = slc.pptxToPdf("lecture.pptx")                    % → lecture.pdf (同じフォルダ)
%   pdf = slc.pptxToPdf("lecture.pptx", "", info.anim)     % 段階に分けるスライドがあるとき
%
%   anim : 元のスライドごとの構造体配列 (slc.readPptxNotes の info.anim)。
%          anim(k).expand が true のスライドは、クリックの段階 0..K ごとに 1 ページにする
%          (段階ごとの図形の表示は slc.pptxAnimation で求めたもの)。
%   非表示スライドは書き出さない。元の .pptx は変更しない (コピーとして開いて操作し、保存しない)。
%   PowerPoint が起動していなければ起動し、終わったら終了する。起動していた場合は開いたままにする。

arguments
    pptxFile string
    pdf string = ""
    anim struct = struct("expand", {})
end

pptxFile = slc.toAbs(pptxFile);
if strlength(pdf) == 0
    [p, name] = fileparts(pptxFile);
    pdf = string(fullfile(p, name + ".pdf"));
end
pdf = slc.toAbs(pdf);

if ~ispc
    error("slc:noPowerPoint", slc.tr("PowerPoint で書き出せるのは Windows だけです。PowerPoint で PDF に書き出し、同じ名前で .pptx の横に置いてください。"));
end
wasRunning = true;
try
    ppt = actxGetRunningServer("PowerPoint.Application");
catch
    wasRunning = false;
    try
        ppt = actxserver("PowerPoint.Application");
    catch e
        error("slc:noPowerPoint", slc.tr("PowerPoint を起動できません (%s)。PowerPoint で PDF に書き出し、同じ名前で .pptx の横に置いてください。"), e.message);
    end
end
try
    pres = ppt.Presentations.Open(char(pptxFile), -1, -1, 0);   % ReadOnly, Untitled (コピー), ウィンドウなし
catch e
    closeAll(ppt, [], wasRunning);
    rethrow(e);
end
cleanup = onCleanup(@() closeAll(ppt, pres, wasRunning));

for k = min(numel(anim), pres.Slides.Count):-1:1     % 後ろから処理する (複製でスライド番号がずれないように)
    if ~anim(k).expand, continue; end
    sl = pres.Slides.Item(k);
    if sl.SlideShowTransition.Hidden == -1, continue; end
    A = anim(k);
    for s = 1:A.K, sl.Duplicate(); end           % 元の直後に K 枚の複製 (どれも同じ内容)
    for s = 0:A.K
        t = pres.Slides.Item(k + s);
        for z = 1:t.Shapes.Count
            sh = t.Shapes.Item(z);
            r = find(A.spid == double(sh.Id), 1);
            if isempty(r)                         % 複製で Id が変わった場合は、元のスライドの同じ z 順の図形で探す
                r = find(A.spid == double(sl.Shapes.Item(z).Id), 1);
            end
            if ~isempty(r) && ~A.vis(r, s + 1), sh.Visible = 0; end
        end
    end
end

if isfile(pdf), delete(pdf); end
pres.SaveAs(char(pdf), 32);                      % ppSaveAsPDF (非表示スライドは出ない)
if ~isfile(pdf), error(slc.tr("PowerPoint で PDF を書き出せませんでした: %s"), pdf); end
end

function closeAll(ppt, pres, wasRunning)
% 開いたコピーを保存せずに閉じ、アプリが起動した PowerPoint なら終了する
if ~isempty(pres)
    try %#ok<TRYNC>
        pres.Saved = -1;
        pres.Close();
    end
end
if ~wasRunning
    try %#ok<TRYNC>
        ppt.Quit();
    end
end
delete(ppt);
end
