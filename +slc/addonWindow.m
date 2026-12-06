function fig = addonWindow(opts)
% ADDONWINDOW  アドオンの窓 (一覧・追加・取り込み・外す・新しく作る。VoicedSlide・AnimatedSlide・RefactoredSlide の［アドオン…］)
%
%   fig = slc.addonWindow(App="AnimatedSlide", OnChange=@() app.reloadAddons(), Theme="light")
%
%   登録は 3 つのアプリで共通 (slc.addonPaths)。変えたら OnChange を呼ぶ (アプリはキャラクター・プラグインの一覧を読み直す)。
%   アドオンの中身は slc.addons の説明と SlideCore の ADDONS.md。

arguments
    opts.App (1, 1) string = ""
    opts.OnChange = []
    opts.Theme (1, 1) string = ""
end
th = slc.uiTheme("light");
if opts.Theme == "dark", th = slc.uiTheme("dark"); end
fig = uifigure(Name=slc.tr("アドオン") + ternary(opts.App ~= "", " - " + opts.App, ""), Position=[140 140 900 520], Visible="off");
if opts.Theme ~= "", theme(fig, opts.Theme); end
g = uigridlayout(fig, [6 1], RowHeight={"fit", "fit", "1x", "fit", "fit", "fit"}, Padding=12, RowSpacing=8);
uilabel(g, Text=slc.tr("アドオン"), FontSize=16, FontWeight="bold", FontColor=th.primary);
uilabel(g, WordWrap="on", FontColor=th.muted, Text=slc.tr("アドオンは、キャラクター・プラグイン・TeX のテーマ・設定の値をアプリに足すフォルダです (目印は slideaddon.json)。登録は VoicedSlide・AnimatedSlide・RefactoredSlide で共通です。ブラウザで動くコード (JS) は使わず、MATLAB のコードは初めて使うときに確かめます。作り方は SlideCore の ADDONS.md にあります。"));
tbl = uitable(g, ColumnName={slc.tr("名前"), "id", slc.tr("版"), slc.tr("使うアプリ"), slc.tr("足すもの"), slc.tr("状態"), slc.tr("場所")}, ...
    ColumnWidth={150, 90, 60, 150, 170, 120, "auto"}, RowName={}, SelectionType="row", Multiselect="off", ...
    SelectionChangedFcn=@(~, ~) onSelect());
detail = uilabel(g, Text="", WordWrap="on");
btns = uigridlayout(g, [1 6], ColumnWidth={"fit", "fit", "fit", "fit", "1x", "fit"}, Padding=0, ColumnSpacing=6);
uibutton(btns, Text=slc.tr("追加 (フォルダ)…"), ButtonPushedFcn=@(~, ~) onAdd(), Tooltip=slc.tr("slideaddon.json のあるフォルダを登録します (フォルダはそのままの場所で使います)"));
uibutton(btns, Text=slc.tr("取り込む (zip)…"), ButtonPushedFcn=@(~, ~) onImport(), Tooltip=sprintf(slc.tr("zip に固めたアドオンを %s に展開します"), slc.userAddonsDir()));
rmBtn = uibutton(btns, Text=slc.tr("外す"), ButtonPushedFcn=@(~, ~) onRemove(), Enable="off");
openBtn = uibutton(btns, Text=slc.tr("フォルダを開く"), ButtonPushedFcn=@(~, ~) onOpen(), Enable="off");
uilabel(btns, Text="");
uibutton(btns, Text=slc.tr("閉じる"), ButtonPushedFcn=@(~, ~) delete(fig));
mk = uigridlayout(g, [1 4], ColumnWidth={"fit", 160, "fit", "1x"}, Padding=0, ColumnSpacing=6);
uilabel(mk, Text=slc.tr("新しいアドオンの id"));
newId = uieditfield(mk, "text", Placeholder="mylab");
uibutton(mk, Text=slc.tr("ひな形を作る…"), ButtonPushedFcn=@(~, ~) onNew(), Tooltip=slc.tr("選んだフォルダの下に、ひな形 (slideaddon.json・README.md・settings.json と空のフォルダ) を作って登録します"));
uilabel(mk, Text="");
A = [];
refresh(false);
fig.Visible = "on";

    function refresh(changed)
        A = slc.addons(Refresh=true, All=true);
        D = cell(numel(A), 7);
        for i = 1:numel(A)
            a = A(i);
            if a.ok
                st = slc.tr("使える");
                if opts.App ~= "" && ~any(a.apps == "*" | a.apps == opts.App), st = slc.tr("このアプリには使わない"); end
            else
                st = slc.tr("使えない");
            end
            D(i, :) = {char(a.name), char(a.id), char(a.version), char(strjoin(a.apps, ", ")), char(strjoin(a.provides, ", ")), char(st), char(a.folder)};
        end
        tbl.Data = D;
        removeStyle(tbl);
        bad = find(~[A.ok]);
        if ~isempty(bad), addStyle(tbl, uistyle(FontColor=th.ngText), "row", bad); end
        tbl.Selection = [];
        onSelect();
        if isempty(A), detail.Text = slc.tr("アドオンはありません。［追加 (フォルダ)…］か［取り込む (zip)…］で足します。"); end
        if changed && ~isempty(opts.OnChange)
            try, opts.OnChange(); catch err, warning("slc:addonWindow", "%s", err.message); end
        end
    end

    function a = selected()
        a = [];
        s = tbl.Selection;
        if ~isempty(s) && s(1) <= numel(A), a = A(s(1)); end
    end

    function onSelect()
        a = selected();
        rmBtn.Enable = ~isempty(a); openBtn.Enable = ~isempty(a);
        if isempty(a), detail.Text = ""; return; end
        t = a.description;
        if ~a.ok, t = slc.tr("使えません: ") + a.problem; end
        if startsWith(a.folder, slc.userAddonsDir()), t = strtrim(t + " " + slc.tr("(取り込んだもの。外すとフォルダを消します)")); end
        detail.Text = t;
    end

    function onAdd()
        d = uigetdir(pwd, slc.tr("アドオンのフォルダ (slideaddon.json のある所) を選んでください"));
        figure(fig);
        if isequal(d, 0), return; end
        try
            a = slc.addAddon(string(d));
            refresh(true);
            uialert(fig, sprintf(slc.tr("%s を足しました。"), a.name), slc.tr("アドオン"), Icon="success");
        catch err
            uialert(fig, err.message, slc.tr("アドオン"));
        end
    end

    function onImport()
        [f, p] = uigetfile("*.zip", slc.tr("アドオンの zip を選んでください"));
        figure(fig);
        if isequal(f, 0), return; end
        z = string(fullfile(p, f));
        try
            a = slc.importAddon(z);
        catch err
            if err.identifier ~= "slc:addonExists", uialert(fig, err.message, slc.tr("アドオン")); return; end
            c = uiconfirm(fig, err.message + newline + slc.tr("入れ替えますか？"), slc.tr("アドオン"), ...
                Options=[slc.tr("入れ替える"), slc.tr("やめる")], DefaultOption=2, CancelOption=2);
            if c ~= slc.tr("入れ替える"), return; end
            try, a = slc.importAddon(z, Replace=true); catch err2, uialert(fig, err2.message, slc.tr("アドオン")); return; end
        end
        refresh(true);
        uialert(fig, sprintf(slc.tr("%s を取り込みました。"), a.name), slc.tr("アドオン"), Icon="success");
    end

    function onRemove()
        a = selected(); if isempty(a), return; end
        imported = startsWith(a.folder, slc.userAddonsDir());
        if imported
            msg = sprintf(slc.tr("%s を外し、取り込んだフォルダを消します:\n%s"), a.name, a.folder);
        else
            msg = sprintf(slc.tr("%s の登録を外します (フォルダは消しません):\n%s"), a.name, a.folder);
        end
        c = uiconfirm(fig, msg, slc.tr("アドオン"), Options=[slc.tr("外す"), slc.tr("やめる")], DefaultOption=2, CancelOption=2);
        if c ~= slc.tr("外す"), return; end
        try
            if imported, rmdir(a.folder, "s"); else, slc.removeAddon(a.folder); end
        catch err
            uialert(fig, err.message, slc.tr("アドオン")); return
        end
        refresh(true);
    end

    function onOpen()
        a = selected(); if isempty(a) || ~isfolder(a.folder), return; end
        openFolder(a.folder);
    end

    function onNew()
        id = strtrim(string(newId.Value));
        if isempty(regexp(id, '^[A-Za-z][A-Za-z0-9_-]*$', "once"))
            uialert(fig, slc.tr("id には、英字で始まる英数字・-・_ を使ってください (例: mylab)。"), slc.tr("アドオン")); return
        end
        d = uigetdir(pwd, slc.tr("ひな形を作るフォルダを選んでください (その下に id の名前のフォルダを作ります)"));
        figure(fig);
        if isequal(d, 0), return; end
        try
            apps = "*"; if opts.App ~= "", apps = opts.App; end
            f = slc.newAddon(id, Folder=string(d), Apps=apps, Register=true);
        catch err
            uialert(fig, err.message, slc.tr("アドオン")); return
        end
        refresh(true);
        openFolder(f);
    end
end

function openFolder(f)
if ispc
    winopen(f);
elseif ismac
    system("open """ + f + """ &");
else
    system("xdg-open """ + f + """ >/dev/null 2>&1 &");
end
end

function v = ternary(c, a, b)
if c, v = a; else, v = b; end
end
