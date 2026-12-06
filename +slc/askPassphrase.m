function pass = askPassphrase(parent, msg, opts)
% ASKPASSPHRASE  合言葉を聞く小さな窓 (入力は伏せ字。uifigure には伏せ字の欄が無いので resources/slc-crypt.html で)
%
%   pass = slc.askPassphrase(fig, "書き出す声を暗号化する合言葉を決めてください", Confirm=true)
%   pass = slc.askPassphrase(fig, "合言葉を入れてください")      % "" なら やめた
%
%   Confirm=true なら 2 回入れてもらい、違えば窓の中で知らせる。合言葉はどこにも保存しない。

arguments
    parent = []
    msg (1,1) string = ""
    opts.Confirm (1,1) logical = false
    opts.Title (1,1) string = ""
end
if strlength(opts.Title) == 0, opts.Title = slc.tr("合言葉"); end
pos = [0 0 460 300 - 60 * ~opts.Confirm];   % はじめの大きさ。見せる前に中身の高さに合わせる (下の "size")
scr = screenOf(parent);                      % 元の窓がある画面 (無ければ主な画面)
if ~isempty(parent) && isvalid(parent)
    p = parent.Position; pos(1:2) = p(1:2) + (p(3:4) - pos(3:4)) / 2;
else
    pos(1:2) = scr(1:2) + (scr(3:4) - pos(3:4)) / 2;
end
pos = inScreen(pos, scr);
fig = uifigure(Name=opts.Title, Position=pos, Resize="off", WindowStyle="modal", Visible="off");
st = struct(loaded=false, done=false, pass="", h=0);
h = uihtml(fig, Position=[0 0 pos(3:4)], HTMLSource=fullfile(slc.coreRoot(), "resources", "slc-crypt.html"), ...
    HTMLEventReceivedFcn=@onEvent);
fig.CloseRequestFcn = @(~, ~) finish("");
t0 = tic;
while ~st.loaded && toc(t0) < 30, pause(0.02); end
sendEventToHTMLSource(h, "ask", struct(msg=msg, confirm=opts.Confirm, l1=slc.tr("合言葉"), l2=slc.tr("合言葉 (もう一度)"), ...
    ok=slc.tr("OK"), cancel=slc.tr("やめる"), mismatch=slc.tr("2 回の合言葉が違います"), empty=slc.tr("合言葉を入れてください")));
% 窓の高さを中身に合わせ (文字の大きさの設定・英語・長い説明で欄やボタンがはみ出していた)、画面の中に収める
t0 = tic;
while st.h == 0 && toc(t0) < 3, pause(0.02); end
if st.h > 0
    top = pos(2) + pos(4);
    pos(4) = min(st.h + 12, scr(4) - 80);
    pos(2) = top - pos(4);
    pos = inScreen(pos, scr);
    fig.Position = pos; h.Position = [0 0 pos(3:4)];
end
fig.Visible = "on";
while ~st.done && isvalid(fig), pause(0.05); end
pass = st.pass;
% 後始末は自分で (入れ子の関数を渡したコールバックが作業領域を残すので、onCleanup は呼ばれない。slc.cryptFile と同じ)
if isvalid(h), h.HTMLEventReceivedFcn = []; end
if isvalid(fig), fig.CloseRequestFcn = []; delete(fig); end

    function onEvent(~, e)
        switch string(e.HTMLEventName)
            case "loaded", st.loaded = true;
            case "size",   st.h = double(e.HTMLEventData.h);
            case "pass",   finish(string(e.HTMLEventData.pass));
            case "cancel", finish("");
        end
    end
    function finish(v)
        st.pass = v; st.done = true;
    end
end

function scr = screenOf(parent)
% 元の窓の真ん中がある画面 [左 下 幅 高さ] (MonitorPositions。見つからなければ主な画面)
scr = get(groot, "ScreenSize");
M = get(groot, "MonitorPositions");
if isempty(parent) || ~isvalid(parent) || isempty(M), return; end
c = parent.Position(1:2) + parent.Position(3:4) / 2;
k = find(c(1) >= M(:, 1) & c(1) < M(:, 1) + M(:, 3) & c(2) >= M(:, 2) & c(2) < M(:, 2) + M(:, 4), 1);
if ~isempty(k), scr = M(k, :); end
end

function pos = inScreen(pos, scr)
% 窓を画面の中に収める (上は題の帯の分、下はタスクバーの分を空ける)
pos(1) = min(max(pos(1), scr(1)), scr(1) + scr(3) - pos(3));
pos(2) = min(max(pos(2), scr(2) + 48), scr(2) + scr(4) - pos(4) - 40);
end
