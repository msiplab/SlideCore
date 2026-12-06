function fig = signWindow(opts)
% SIGNWINDOW  署名の窓 (書き出しに署名を付けるかどうか・鍵を作る・選ぶ・指紋・確かめる。3 つのアプリの［署名…］)
%
%   fig = slc.signWindow(App="AnimatedSlide", Theme="light")
%
%   設定はこの PC のもので、3 つのアプリで共通 (slc.signSetting)。鍵は slc.userKeysDir() に作る (slc.signKeys)。
%   署名を入れておくと、アプリは書き出しの最後にファイルの横へ <名前>.slcsig を作る (slc.signOutputs)。
%   受け取った人は、［公開鍵と確かめるページを書き出す…］で出したページ (slc-sign.html) をブラウザで開いて確かめる。

arguments
    opts.App (1, 1) string = ""
    opts.Theme (1, 1) string = ""
end
th = slc.uiTheme("light");
if opts.Theme == "dark", th = slc.uiTheme("dark"); end
tr = @slc.tr;
fig = uifigure(Name=tr("署名") + ternary(opts.App ~= "", " - " + opts.App, ""), Position=[160 160 760 500], Visible="off");
if opts.Theme ~= "", theme(fig, opts.Theme); end
g = uigridlayout(fig, [9 1], RowHeight={"fit", "fit", "fit", "fit", "fit", "fit", "fit", "1x", "fit"}, Padding=12, RowSpacing=8);   % 8 行目 (知らせの欄) が伸びる
uilabel(g, Text=tr("署名"), FontSize=16, FontWeight="bold", FontColor=th.primary);
uilabel(g, WordWrap="on", FontColor=th.muted, Text=tr("書き出したファイル (PDF・HTML・.aslpres・.pptx・動画など) の横に、署名のファイル (.slcsig) を作ります。受け取った人は、ファイルが書き換えられていないかと、どの鍵で署名されたかを確かめられます。本人の鍵かどうかは「鍵の指紋」で確かめるので、指紋を自分のサイトなど公式の場所に載せてください。署名の無い偽物が出回ること自体は止められません。"));
onBox = uicheckbox(g, Text=tr("書き出したファイルに署名を付ける (3 つのアプリで共通の設定)"), ValueChangedFcn=@(c, ~) onEnable(c.Value));
kg = uigridlayout(g, [3 3], ColumnWidth={"fit", "1x", "fit"}, RowHeight={"fit", "fit", "fit"}, Padding=0, RowSpacing=4, ColumnSpacing=8);
uilabel(kg, Text=tr("署名の鍵"));
keyLbl = uilabel(kg, Text="", WordWrap="on"); keyLbl.Layout.Column = [2 3];
uilabel(kg, Text=tr("名前"));
nameLbl = uilabel(kg, Text=""); nameLbl.Layout.Column = [2 3];
uilabel(kg, Text=tr("鍵の指紋"));
fpField = uieditfield(kg, "text", Editable="off", FontName="monospaced");
copyBtn = uibutton(kg, Text=tr("コピー"), ButtonPushedFcn=@(~, ~) onCopy());
mk = uigridlayout(g, [1 4], ColumnWidth={"fit", "1x", "fit", "fit"}, RowHeight={"fit"}, Padding=0, ColumnSpacing=6);
uilabel(mk, Text=tr("新しい鍵の名前"));
newName = uieditfield(mk, "text", Placeholder=tr("例: Taro Yamada (署名に入る名前)"));
wrapBox = uicheckbox(mk, Text=tr("合言葉で包む"), Value=true, Tooltip=tr("秘密の鍵のファイルを合言葉で暗号化します。署名のたびに合言葉が要ります (MATLAB を閉じるまでは 1 回)。"));
uibutton(mk, Text=tr("鍵を作る…"), ButtonPushedFcn=@(~, ~) onMake(), Tooltip=sprintf(tr("鍵の組を %s に作ります"), slc.userKeysDir()));
b1 = uigridlayout(g, [1 3], ColumnWidth={"fit", "fit", "1x"}, RowHeight={"fit"}, Padding=0, ColumnSpacing=6);
uibutton(b1, Text=tr("鍵を選ぶ…"), ButtonPushedFcn=@(~, ~) onPick(), Tooltip=tr("前に作った秘密の鍵 (…_sign_private.json) を選びます"));
pubBtn = uibutton(b1, Text=tr("公開鍵と確かめるページを書き出す…"), ButtonPushedFcn=@(~, ~) onExport(), ...
    Tooltip=tr("選んだフォルダに、公開の鍵 (…_sign_public.json) と、ブラウザで署名を確かめるページ (slc-sign.html) を写します。どちらも配ってかまいません。"));
uilabel(b1, Text="");
b2 = uigridlayout(g, [1 3], ColumnWidth={"fit", "fit", "1x"}, RowHeight={"fit"}, Padding=0, ColumnSpacing=6);
signBtn = uibutton(b2, Text=tr("ファイルに署名…"), ButtonPushedFcn=@(~, ~) onSign(), Tooltip=tr("選んだファイルの横に .slcsig を作ります (前に書き出したファイルにも付けられます)"));
uibutton(b2, Text=tr("ファイルを確かめる…"), ButtonPushedFcn=@(~, ~) onVerify(), Tooltip=tr("選んだファイルを、横の .slcsig で確かめます"));
uilabel(b2, Text="");
status = uitextarea(g, Editable="off", Value="");
bb = uigridlayout(g, [1 2], ColumnWidth={"1x", "fit"}, RowHeight={"fit"}, Padding=0);
uilabel(bb, Text="");
uibutton(bb, Text=tr("閉じる"), ButtonPushedFcn=@(~, ~) delete(fig));
refresh();
fig.Visible = "on";

    function refresh()
        s = slc.signSetting();
        onBox.Value = s.enabled;
        if s.hasKey
            keyLbl.Text = s.keyFile; nameLbl.Text = s.author + ternary(s.wrapped, "  " + tr("(合言葉で包んである)"), "");
            fpField.Value = s.fingerprint;
        elseif strlength(s.keyFile) > 0
            keyLbl.Text = sprintf(tr("見つかりません: %s"), s.keyFile); nameLbl.Text = ""; fpField.Value = "";
        else
            keyLbl.Text = tr("(まだありません。下で作るか、前に作った鍵を選びます)"); nameLbl.Text = ""; fpField.Value = "";
        end
        for h = [copyBtn, pubBtn, signBtn], h.Enable = s.hasKey; end
    end

    function say(t), status.Value = splitlines(string(t)); end

    function onEnable(v)
        s = slc.signSetting(Enabled=v);
        if v && ~s.hasKey, say(tr("署名の鍵がまだありません。下で鍵を作るか、前に作った鍵を選んでください。")); end
    end

    function onCopy()
        clipboard("copy", char(fpField.Value));
        say(tr("鍵の指紋をコピーしました。自分のサイトなど公式の場所に載せてください。"));
    end

    function onMake()
        author = strtrim(string(newName.Value));
        if strlength(author) == 0, uialert(fig, tr("新しい鍵の名前 (署名に入る名前) を入れてください。"), tr("署名")); return; end
        pass = "";
        if wrapBox.Value
            pass = slc.askPassphrase(fig, tr("秘密の鍵を包む合言葉を決めてください。忘れると、この鍵では署名できなくなります。"), Confirm=true, Title=tr("署名"));
            if strlength(pass) == 0, return; end
        end
        base = regexprep(lower(author), "[^a-z0-9]+", "_"); base = regexprep(base, "^_+|_+$", "");
        if strlength(base) == 0, base = "author"; end
        name = base; n = 1;
        while isfile(fullfile(slc.userKeysDir(), name + "_sign_private.json")), n = n + 1; name = base + "_" + n; end
        try
            [~, priv, fp] = slc.signKeys(slc.userKeysDir(), name, Author=author, Passphrase=pass);
        catch err
            uialert(fig, err.message, tr("署名")); return
        end
        slc.signSetting(KeyFile=priv);
        slc.signOutputs("forget");
        refresh();
        say(sprintf(tr("鍵を作りました。\n秘密の鍵: %s\n  このファイルは人に渡さず、控えを安全な場所に取ってください (無くすと同じ指紋の鍵は作り直せません)。\n鍵の指紋: %s\n  自分のサイトなど公式の場所に載せてください。"), priv, fp));
    end

    function onPick()
        d = slc.userKeysDir(); if ~isfolder(d), d = pwd; end
        [f, p] = uigetfile(fullfile(d, "*_sign_private.json"), tr("秘密の鍵 (…_sign_private.json) を選んでください"));
        figure(fig);
        if isequal(f, 0), return; end
        old = slc.signSetting();
        s = slc.signSetting(KeyFile=string(fullfile(p, f)));
        if ~s.hasKey
            slc.signSetting(KeyFile=old.keyFile);
            uialert(fig, tr("署名の秘密鍵として読めません"), tr("署名")); refresh(); return
        end
        slc.signOutputs("forget");
        refresh();
        say(sprintf(tr("鍵を選びました。鍵の指紋: %s"), s.fingerprint));
    end

    function onExport()
        s = slc.signSetting(); if ~s.hasKey, return; end
        d = uigetdir(pwd, tr("公開鍵と確かめるページを置くフォルダを選んでください"));
        figure(fig);
        if isequal(d, 0), return; end
        try
            k = jsondecode(fileread(s.keyFile, Encoding="UTF-8"));
            pub = struct(type="slc-sign-public-key", version=1, alg=string(k.alg), author=string(k.author), fingerprint=string(k.fingerprint), publicKey=string(k.publicKey));
            [~, n] = fileparts(s.keyFile);
            pubFile = fullfile(d, strrep(string(n), "_sign_private", "_sign_public") + ".json");
            writelines(string(jsonencode(pub, PrettyPrint=true)), pubFile, Encoding="UTF-8");
            page = fullfile(d, "slc-sign.html");
            copyfile(fullfile(slc.coreRoot(), "resources", "slc-sign.html"), page);
            say(sprintf(tr("書き出しました。\n公開の鍵: %s\n確かめるページ: %s\n  ページの場所の後ろに ?key=%s を付けると、指紋を入れた形で開けます。"), pubFile, page, s.fingerprint));
        catch err
            uialert(fig, err.message, tr("署名"));
        end
    end

    function onSign()
        [f, p] = uigetfile("*.*", tr("署名を付けるファイルを選んでください"), MultiSelect="on");
        figure(fig);
        if isequal(f, 0), return; end
        was = slc.signSetting().enabled;
        slc.signSetting(Enabled=true);               % この操作の間だけ (設定の印が切ってあっても付けられるように)
        try
            [sg, msgs] = slc.signOutputs(string(fullfile(p, string(f))), App=opts.App, Parent=fig);
        catch err
            sg = strings(0, 1); msgs = string(err.message);
        end
        slc.signSetting(Enabled=was);
        say(strjoin([msgs; sg], newline));
    end

    function onVerify()
        [f, p] = uigetfile("*.*", tr("確かめるファイルを選んでください (横に .slcsig があるもの)"));
        figure(fig);
        if isequal(f, 0), return; end
        try
            r = slc.verifyFile(string(fullfile(p, f)));
        catch err
            uialert(fig, err.message, tr("署名")); return
        end
        mine = slc.signSetting().fingerprint;
        if r.ok
            t = tr("署名は正しく、ファイルは書き換えられていません。");
            if strlength(mine) > 0 && r.fingerprint == mine, t = t + newline + tr("今選んでいる自分の鍵で署名したものです。");
            else, t = t + newline + tr("本人の鍵かどうかは、下の指紋を、作者が公式の場所に載せている指紋と見比べて確かめてください。"); end
        else
            why = dictionary(["nosig", "format", "signature", "size", "hash", "key"], ...
                [tr("横に署名のファイル (.slcsig) がありません。"), tr("署名のファイルを読めません。"), tr("署名のファイルの中身が書き換えられています。"), ...
                 tr("ファイルが、署名されたものと違います (大きさが違います)。"), tr("ファイルが、署名されたものと違います (中身が書き換えられています)。"), tr("署名は別の鍵のものです。")]);
            t = tr("確かめられませんでした: ") + why(r.reason);
        end
        if strlength(r.fingerprint) > 0
            t = t + newline + sprintf(tr("鍵の指紋: %s\n名前 (署名した人が書いたもの): %s\n署名した日時: %s\n書き出したアプリ: %s"), r.fingerprint, r.author, r.signedAt, r.app);
        end
        say(t);
    end
end

function y = ternary(c, a, b)
if c, y = a; else, y = b; end
end
