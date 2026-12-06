function cover = startCover(fig, opts)
% STARTCOVER  アプリの窓を作った直後に「起動中…」の板を出す (画面の部品を作り終えるまでの間)
%
%   cover = slc.startCover(fig, App="VoicedSlide", Logo=logoFile())
%   … 窓 fig いっぱいの板を置いてすぐに描く。アプリはその後、画面の部品を Visible="off" の
%     uigridlayout に作り、終わったら slc.endCover(cover) で見せて板を消す。
%
%   起動に時間がかかる PC (Windows の ARM の上の x64 の MATLAB で 50 秒ほど) で、窓が出ないまま
%   待たされないように。uifigure はあとから作った部品が上に重なるので、
%   板を先に作り、画面の部品は見えないまま作る。

arguments
    fig (1, 1) matlab.ui.Figure
    opts.App string = ""
    opts.Logo string = ""
end
sz = fig.Position(3:4);
cover = uipanel(fig, Position=[0 0 sz], BorderType="none", Tag="slcStartCover", ...
    AutoResizeChildren="off");
th = slc.uiTheme(themeMode(fig));
y = sz(2) / 2;
if strlength(opts.Logo) > 0 && isfile(opts.Logo)
    uiimage(cover, ImageSource=opts.Logo, Position=[sz(1) / 2 - 32, y + 40, 64, 64], ScaleMethod="fit");
end
uilabel(cover, Text=sprintf(slc.tr("%s を起動しています…"), opts.App), Position=[0 y - 4 sz(1) 36], ...
    HorizontalAlignment="center", FontSize=20, FontWeight="bold", FontColor=th.primary);
uilabel(cover, Text=slc.tr("初めての起動は 1 分ほどかかることがあります。そのままお待ちください。"), ...
    Position=[0 y - 36 sz(1) 24], HorizontalAlignment="center", FontColor=th.muted);
drawnow;
end

function m = themeMode(fig)
m = "light";
try
    if string(fig.Theme.BaseColorStyle) == "dark", m = "dark"; end
catch
end
end
