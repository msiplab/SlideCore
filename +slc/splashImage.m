function file = splashImage(file, opts)
% SPLASHIMAGE  単独アプリ (Windows) の起動画面の画像を作る (MATLAB Runtime が立ち上がるまでの間に出る)
%
%   slc.splashImage("splash.png", App="VoicedSlide", Version="1.13.0", Logo=logoFile())
%
%   tools/buildApp が Windows で compiler.build.standaloneWindowsApplication の ExecutableSplashScreen に渡す
%   (Runtime の起動だけで数十秒かかる PC があるので、起動中であることを示す)。Runtime が立ち上がった後は、アプリの窓の slc.startCover が引き継ぐ。
%   画面の言語の設定はまだ読めないので、日本語と英語を並べる。

arguments
    file string
    opts.App string
    opts.Version string = ""
    opts.Logo string = ""
end
W = 400; H = 400;      % 正方形 (MATLAB Compiler は起動画面の絵を 400×400 に引き伸ばして組み込むので、初めからその形で描く)
th = slc.uiTheme("light");
f = figure(Visible="off", Units="pixels", Position=[100 100 W H], Color="w", MenuBar="none", ToolBar="none");
c = onCleanup(@() close(f));
ax = axes(f, Units="pixels", Position=[0 0 W H], XLim=[0 W], YLim=[0 H], Visible="off");
hold(ax, "on");
rectangle(ax, Position=[0 H - 10 W 10], FaceColor=th.fill, EdgeColor="none");   % 上の帯 (アプリの基調色)
if strlength(opts.Logo) > 0 && isfile(opts.Logo)
    [img, ~, a] = imread(opts.Logo);
    s = 110 / max(size(img, 1:2));
    w = size(img, 2) * s; h = size(img, 1) * s;
    im = image(ax, [W / 2 - w / 2, W / 2 + w / 2], [290 + h / 2, 290 - h / 2], img);
    if ~isempty(a), im.AlphaData = double(a) / double(intmax(class(a))); end
end
font = "Yu Gothic UI";
if ~ismember(font, listfonts()), font = get(groot, "defaultTextFontName"); end
txt = @(y, s, sz, col, wt) text(ax, W / 2, y, s, FontSize=sz, Color=col, FontWeight=wt, ...
    HorizontalAlignment="center", FontName=font, Interpreter="none", FontUnits="pixels");
txt(195, strtrim(opts.App + " " + opts.Version), 26, th.primary, "bold");
txt(145, "起動しています… / Starting…", 18, [0.15 0.15 0.15], "normal");
txt(92, "初めての起動は 1 分ほどかかることがあります", 13, th.muted, "normal");
txt(68, "The first start can take about a minute", 13, th.muted, "normal");
set(ax, XLim=[0 W], YLim=[0 H], YDir="normal");   % image が向きと範囲を変えるので戻す
f.PaperPositionMode = "auto"; f.InvertHardcopy = "off";
print(f, file, "-dpng", "-r96");                 % 窓の大きさのまま (exportgraphics は白い余白を切る)
end
