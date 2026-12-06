function guardButtons(parent, opts)
% GUARDBUTTONS  窓のボタンを押した直後に「お待ちください…」を出し、処理が終わるまでの二度押しを捨てる
%
%   slc.guardButtons(app.Fig)                       % 窓のすべての uibutton (関数ハンドルのもの)
%   slc.guardButtons(tab)                           % 入れ物 (タブなど) の中だけ。あとから作ったタブに使う
%   slc.guardButtons(app.Fig, Exclude=[b1 b2])      % 処理中にも押せるボタン (止める・閉じるなど) を除く
%   slc.guardButtons(app.Fig, ExcludeFcn="onMicTest")   % 処理の関数の名前 (func2str に含む語) で除く。
%                                                   % 別の窓を開いて、その窓を閉じるまで戻らない処理 (マイクのテスト) は
%                                                   % 除く (その間ずっと「お待ちください…」が出て、元の窓のボタンも効かなくなるため)
%
%   押すと: 窓の上の真ん中に「⏳ お待ちください…」、マウスの形を待ち (watch) にしてすぐに描き、
%   元の処理を呼ぶ。処理の間に押されたボタン (同じ窓のどれでも) は何もしない。終わったら、処理の間に
%   たまったクリックを印が立っているうちに流して捨て (drawnow)、表示を戻す。
%   押した後の反応が遅いと、押されたか分からず何度も押してしまうため。
%
%   元の Interruptible はそのまま (off のボタンの間のクリックは BusyAction="cancel" で捨てられる)。
%   処理の中で別の窓 (確かめの窓・選ぶ窓) を待つものも、その窓のボタンは別の窓なので止めない。
%   アプリが窓の部品を作り終えてから呼ぶ。あとから作った部品 (初めて開いたときに作るタブ) には、その入れ物で
%   もう一度呼ぶ (包んだボタンはもう包まない)。

arguments
    parent (1, 1)
    opts.Exclude = []
    opts.ExcludeFcn string = strings(0)
    opts.Message string = "⏳ " + slc.tr("お待ちください…")
end
fig = ancestor(parent, "figure");
for b = reshape(findall(parent, Type="uibutton"), 1, [])
    if ~isempty(opts.Exclude) && any(b == opts.Exclude), continue; end
    fn = b.ButtonPushedFcn;
    if ~isa(fn, "function_handle"), continue; end
    if startsWith(func2str(fn), "@(src,evt)press("), continue; end   % もう包んである
    if ~isempty(opts.ExcludeFcn) && contains(func2str(fn), opts.ExcludeFcn), continue; end
    msg = opts.Message;
    b.ButtonPushedFcn = @(src, evt) press(fn, src, evt, fig, msg);
    b.BusyAction = "cancel";
end
end

function press(fn, src, evt, fig, msg)
if ~isvalid(fig), return; end
if isappdata(fig, "slcPressing") && getappdata(fig, "slcPressing"), return; end   % 処理の間の二度押し
setappdata(fig, "slcPressing", true);
ptr = fig.Pointer;
t = toast(fig, msg);
c = onCleanup(@() release(fig, ptr, t)); %#ok<NASGU>
fig.Pointer = "watch";
drawnow;                                          % 押したことをすぐに見せる
fn(src, evt);
end

function release(fig, ptr, t)
if ~isvalid(fig), return; end                     % 処理の中で窓を作り直したとき (画面の言語)
try, drawnow; catch, end                          % たまったクリックを、印が立っている間に流して捨てる
setappdata(fig, "slcPressing", false);
if isvalid(t), t.Visible = "off"; end
fig.Pointer = ptr;
end

function t = toast(fig, msg)
% 窓の上の真ん中の知らせ。初めて押したときに作る (あとから作った部品は上に重なる)
t = findall(fig, Tag="slcBusyToast");
w = 300; h = 34; sz = fig.Position(3:4);
pos = [max(0, (sz(1) - w) / 2), max(0, sz(2) - h - 8), w, h];
if isempty(t) || ~isvalid(t(1))
    th = slc.uiTheme("light");
    t = uilabel(fig, Tag="slcBusyToast", HorizontalAlignment="center", FontWeight="bold", FontSize=14, ...
        BackgroundColor=th.fill, FontColor=th.onPrimary);
else
    t = t(1);
end
t.Text = msg; t.Position = pos; t.Visible = "on";
end
