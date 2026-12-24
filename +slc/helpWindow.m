function fig = helpWindow(manualFile, opts)
% HELPWINDOW  ヘルプ・アシストの窓 (マニュアルに基づいて操作の質問に答える。VoicedSlide と AnimatedSlide の［？ 聞く］)
%
%   fig = slc.helpWindow("MANUAL.md", App="AnimatedSlide", Cfg=cfg, Lang="ja")
%
%   答える AI: PC の中 (Ollama。既定) / ChatGPT (OpenAI) / Claude (Anthropic) / Gemini (Google) / 検索だけ (AI を使わない)。
%   送るのは質問とマニュアルの節だけ (アプリの状態・ファイル・セリフ・音声は送らない)。PC の外の AI に送るときは、
%   毎回、送る中身を見せて確かめる。cfg.localOnly がオンなら PC の外の AI は選べない。
%   API キーは［キーを登録…］で MATLAB の保管庫 (setSecret) に入れる (project.json には書かない)。
%   単独アプリ (MATLAB Runtime) では保管庫が使えないので、ボタンは［キーの入れ方…］になり、環境変数の入れ方を出す。

arguments
    manualFile (1,1) string
    opts.App (1,1) string = "VoicedSlide"
    opts.Cfg struct = struct()
    opts.Lang (1,1) string = "ja"
end
cfg = opts.Cfg;
localOnly = isfield(cfg, "localOnly") && logical(cfg.localOnly);
ollamaUrl = "http://localhost:11434";
if isfield(cfg, "ollamaUrl") && strlength(string(cfg.ollamaUrl)) > 0, ollamaUrl = string(cfg.ollamaUrl); end
S = slc.helpIndex(manualFile);

names = [slc.tr("PC の中 (Ollama)"), slc.tr("ChatGPT (OpenAI)"), slc.tr("Claude (Anthropic)"), slc.tr("Gemini (Google)"), slc.tr("検索だけ (AI を使わない)")];
ids = ["ollama", "openai", "anthropic", "gemini", "none"];
externalIds = ["openai", "anthropic", "gemini"];
if localOnly, keep = ~ismember(ids, externalIds); names = names(keep); ids = ids(keep); end
last = string(getpref("SlideCore", "helpProvider", "ollama"));
if ~ismember(last, ids), last = ids(1); end

fig = uifigure(Name=slc.tr("ヘルプ・アシスト") + " - " + opts.App, Position=[120 120 820 640]);
g = uigridlayout(fig, [6 1], RowHeight={"fit", "fit", 70, "fit", "1x", 150}, Padding=10, RowSpacing=6);
top = uigridlayout(g, [1 5], ColumnWidth={"fit", 210, 70, 170, "fit"}, Padding=0, ColumnSpacing=6);
uilabel(top, Text=slc.tr("答える AI"));
dd = uidropdown(top, Items=names, ItemsData=ids, Value=last, ValueChangedFcn=@(~, ~) onProvider());
uilabel(top, Text=slc.tr("モデル"), HorizontalAlignment="right");
model = uieditfield(top, "text", Placeholder=slc.tr("(既定)"), Tooltip=slc.tr("空なら既定 (Ollama は入っている最初のモデル、ChatGPT は gpt-4.1、Claude は claude-opus-5-5、Gemini は gemini-2.5-flash)"));
keyText = slc.tr("キーを登録…"); if isdeployed, keyText = slc.tr("キーの入れ方…"); end
keyBtn = uibutton(top, Text=keyText, ButtonPushedFcn=@(~, ~) onKey());
note = uilabel(g, Text="", WordWrap="on", FontSize=11);
q = uitextarea(g, Placeholder=slc.tr("操作の質問を書いてください (例: 自分の声で吹き込んだ音声を使うには？)"));
row = uigridlayout(g, [1 2], ColumnWidth={"1x", 120}, Padding=0);
status = uilabel(row, Text="", FontColor=[0.4 0.4 0.4]);
ask = uibutton(row, Text=slc.tr("聞く"), ButtonPushedFcn=@(~, ~) onAsk(), FontWeight="bold");
ans_ = uitextarea(g, Editable="off", WordWrap="on", Value=slc.tr("答えはここに出ます。答えの下に、AI に渡したマニュアルの段落をそのまま出します。下の一覧は近い節です (選ぶと節の本文が出ます)。"));
low = uigridlayout(g, [1 2], ColumnWidth={300, "1x"}, Padding=0);
src = uilistbox(low, Items={}, ValueChangedFcn=@(~, ~) onSource());
body = uitextarea(low, Editable="off", WordWrap="on");
hit = zeros(1, 0);
onProvider();

    function onProvider()
        p = string(dd.Value);
        setpref("SlideCore", "helpProvider", p);
        external = ismember(p, externalIds);
        keyBtn.Visible = external;
        model.Enable = p ~= "none";
        if external
            note.Text = slc.tr("質問とマニュアルの節を PC の外の AI に送ります。送る前に、毎回その中身を見せて確かめます。アプリの状態・ファイル・セリフ・音声は送りません。API キー (従量課金) が要ります。");
            if p == "gemini", note.Text = note.Text + " " + slc.tr("Gemini の無料枠のキーでは、送った内容が Google のサービス改善に使われることがあります (課金を設定したキーなら使われません)。"); end
        elseif p == "ollama"
            note.Text = slc.tr("PC の中の Ollama が答えます (外には送りません)。小さなモデルは間違えることがあるので、答えの下に並ぶマニュアルの段落でも確かめてください。");
        else
            note.Text = slc.tr("AI を使わず、質問に近いマニュアルの節を並べます。");
        end
        if localOnly, note.Text = note.Text + " " + slc.tr("(「ローカルだけで処理する」がオンなので、PC の外の AI は選べません)"); end
    end

    function onKey()
        p = string(dd.Value);
        name = "OPENAI_API_KEY"; if p == "anthropic", name = "ANTHROPIC_API_KEY"; elseif p == "gemini", name = "GEMINI_API_KEY"; end
        if isdeployed
            % 単独アプリでは保管庫 (setSecret) が使えない (MATLAB Compiler が外す)。環境変数から読む
            have = strlength(string(getenv(name))) > 0;
            msg = sprintf(slc.tr("単独アプリでは MATLAB の保管庫が使えないので、API キーは環境変数 %s から読みます。\n\nWindows では、コマンドプロンプトで\n    setx %s ""(キー)""\nと打ってから、このアプリを起動し直してください。\nキーは PC のユーザーの環境変数に残ります。共用の PC では入れず、使わなくなったら setx %s """" で消してください。\n\n今は %s"), ...
                name, name, name, ternary(have, slc.tr("入っています。"), slc.tr("入っていません。")));
            uialert(fig, msg, slc.tr("キーの入れ方…"), Icon="info");
            return
        end
        try
            feval("setSecret", name);                % MATLAB が伏せ字で聞く (保管庫に入れる)。feval なのは単独アプリの組み立てで警告を出さないため
            status.Text = sprintf(slc.tr("%s を登録しました。"), name);
        catch err
            status.Text = sprintf(slc.tr("キーを登録できませんでした (%s)。環境変数 %s に入れても使えます。"), err.message, name);
        end
    end

    function onAsk()
        question = strtrim(join(string(q.Value), newline));
        if strlength(question) == 0, status.Text = slc.tr("質問を書いてください。"); return; end
        p = string(dd.Value);
        hit = slc.helpSearch(question, S, 4);
        showSources();
        if isempty(hit)
            ans_.Value = slc.tr("マニュアルに、質問に近い節が見つかりませんでした。言い方を変えてみてください。");
            return
        end
        % AI に渡すのは節の中の、質問に近い段落だけ (節を丸ごと渡すと、小さなモデルが正しい段落を拾えなかった。0.10.2)
        P = slc.helpPassages(question, S(hit));
        if isempty(P), P = S(hit(1)); end
        if p == "none"
            ans_.Value = [slc.tr("質問に近いマニュアルの段落です (近い順):"); ""; passageLines(P, true)];
            src.Value = hit(1); onSource();
            return
        end
        try
            req = slc.helpAsk(question, P, p, Model=string(model.Value), App=opts.App, Lang=opts.Lang, ...
                OllamaUrl=ollamaUrl, LocalOnly=localOnly, DryRun=true);
            if ismember(p, externalIds) && ~confirmSend(req), status.Text = slc.tr("送るのをやめました。"); return; end
            ask.Enable = "off"; status.Text = slc.tr("考えています…"); drawnow;
            t0 = tic;
            [a, info] = slc.helpAsk(question, P, p, Model=string(model.Value), App=opts.App, Lang=opts.Lang, ...
                OllamaUrl=ollamaUrl, LocalOnly=localOnly);
            % 答えの下に、AI に渡した段落をそのまま見せる (AI の答えを確かめられるように。0.10.2)
            ans_.Value = [splitlines(a); ""; slc.tr("―― 根拠にしたマニュアルの段落 (答えと食い違うときは、こちらが正しい) ――"); passageLines(P)];
            status.Text = sprintf(slc.tr("%s (%s) が %.0f 秒で答えました。"), dd.Items{dd.ValueIndex}, info.model, toc(t0));
        catch err
            ans_.Value = slc.tr("答えを得られませんでした: ") + err.message;
            status.Text = "";
        end
        ask.Enable = "on";
    end

    function ok = confirmSend(req)
        dest = dd.Items{dd.ValueIndex};
        qtext = extractBefore(extractAfter(req.user, "<question>" + newline), newline + "</question>");
        msg = sprintf(slc.tr("次の内容を %s (%s) に送ります。\n\n質問:\n%s\n\nマニュアルの節 (%d):\n%s\n\n合計 %d 文字。アプリの状態・ファイル・セリフ・音声は送りません。"), ...
            dest, req.model, qtext, numel(req.titles), "・" + join(req.titles, newline + "・"), req.chars);
        a = uiconfirm(fig, msg, slc.tr("PC の外の AI に送る"), Options=[slc.tr("送る"), slc.tr("やめる")], ...
            DefaultOption=2, CancelOption=2, Icon="warning");
        ok = a == slc.tr("送る");
    end

    function L = passageLines(P, plain)
        % plain: 表を読みやすい行に直す (検索だけのとき。AI の答えの下は AI に渡したとおりに出す)
        if nargin < 2, plain = false; end
        L = strings(0, 1);
        for i = 1:numel(P)
            t = splitlines(P(i).text); if plain, t = slc.helpPlain(P(i).text); end
            L = [L; "【" + P(i).title + "】"; t; ""]; %#ok<AGROW>
        end
    end

    function showSources()
        if isempty(hit), src.Items = {}; body.Value = ""; return; end
        % 一覧は節の名前だけ (章の名前まで出すと後ろが切れた)。章の名前は本文の 1 行目に出す
        t = string({S(hit).title});
        leaf = arrayfun(@(x) string(regexprep(x, "^.* > ", "")), t);
        dup = ismember(leaf, leaf(sum(leaf(:) == leaf, 1) > 1));
        leaf(dup) = t(dup);                                  % 同じ名前の節が並ぶときだけ章の名前も
        src.Items = cellstr(leaf);
        src.ItemsData = num2cell(hit);
        body.Value = "";
    end

    function onSource()
        if isempty(src.Value), return; end
        k = src.Value; if iscell(k), k = k{1}; end
        body.Value = ["【" + S(k).title + "】"; slc.helpPlain(S(k).text)];
    end
end

function v = ternary(c, a, b)
if c, v = a; else, v = b; end
end
