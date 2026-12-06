function out = signRun(op, in, opts)
% SIGNRUN  署名の部品 (resources/slc-sign.html) を見えない uihtml で動かす (MATLAB に Java が無くても、ブラウザと同じ WebCrypto で)
%
%   k = slc.signRun("makeKeys", struct(author="…", pass=""))                          … 鍵の組 {pub, priv}
%   s = slc.signRun("sign", struct(meta=…, priv=…, pass=""), File="a.pdf")             … 署名のファイルの中身 (meta.size・meta.sha256 はファイルから入れる)
%   r = slc.signRun("verify", struct(sig=<署名の JSON の文字>, expect=""), File="a.pdf")  … 確かめた結果 (file.size・file.sha256 はファイルから入れる)
%
%   使うのは slc.signKeys・slc.signFile・slc.verifyFile。ページはネットワークに何も送らない。
%   File の SHA-256 は、OS の道具 (sha256sum・shasum・certutil) があればそれで計算する。無いか失敗したら、区切り (4 MiB) ごとに
%   ページへ渡して計算する (ページの JavaScript。受け取った人のブラウザと同じ計算。Hash="page" で必ずこちら)。
%   後始末は try / catch で行う (uihtml のコールバックに入れ子の関数を渡すと作業領域が残り、onCleanup では見えない窓が溜まった)。

arguments
    op (1,1) string
    in (1,1) struct = struct()
    opts.File (1,1) string = ""
    opts.ChunkSize (1,1) double = 4 * 2^20
    opts.Hash (1,1) string {mustBeMember(opts.Hash, ["auto", "page"])} = "auto"
end
st = struct(ready=false, done=false, json="", error="");
fig = []; h = []; fid = -1;
try
    f = [];
    if strlength(opts.File) > 0 && opts.Hash == "auto", f = osHash(opts.File); end   % 速い (45 MB で 0.2 秒。ページでは 25 秒)
    if strlength(opts.File) > 0 && isempty(f)
        fid = fopen(opts.File, "r");
        if fid < 0, error("slc:signRead", "%s", sprintf(slc.tr("読めません: %s"), opts.File)); end
    end
    fig = uifigure(Visible="off", Name="slc sign");
    h = uihtml(fig, HTMLSource=fullfile(slc.coreRoot(), "resources", "slc-sign.html"), HTMLEventReceivedFcn=@onEvent);
    waitFor("ready", 30);
    if fid >= 0
        call("hashStart", "", "");
        while true
            x = fread(fid, opts.ChunkSize, "*uint8")';
            if isempty(x), break; end
            call("hashUpdate", "", string(matlab.net.base64encode(x)));
        end
        fclose(fid); fid = -1;
        f = call("hashEnd", "", "");
    end
    if ~isempty(f)
        if op == "sign", in.meta.size = f.size; in.meta.sha256 = string(f.sha256);
        else, in.file = struct(size=f.size, sha256=string(f.sha256)); end
    end
    out = call(op, string(jsonencode(in)), "");
catch err
    cleanup();
    rethrow(err);
end
cleanup();

    function y = call(name, json, data)
        st.done = false; st.json = ""; st.error = "";
        sendEventToHTMLSource(h, "run", struct(id=name, op=name, json=json, data=data));
        waitFor("done", 120);
        switch st.error
            case "", y = jsondecode(st.json);
            case "passphrase", error("slc:signPass", "%s", slc.tr("合言葉が違います (秘密鍵を開けません)"));
            case "key", error("slc:signKey", "%s", slc.tr("署名の秘密鍵として読めません"));
            otherwise, error("slc:sign", "%s", st.error);
        end
    end
    function onEvent(~, e)
        switch string(e.HTMLEventName)
            case "ready", st.ready = true;
            case "result"
                d = e.HTMLEventData;
                st.json = string(d.json); st.error = string(d.error); st.done = true;
        end
    end
    function waitFor(flag, sec)
        t0 = tic;
        while ~st.(flag)                           % 無名関数は st の写しを持つので、入れ子の関数で読む
            if toc(t0) > sec, error("slc:sign", "%s", slc.tr("署名の処理が終わりません")); end
            pause(0.02);
        end
    end
    function cleanup()
        if ~isempty(h) && isvalid(h), h.HTMLEventReceivedFcn = []; end   % 入れ子の関数への参照を切ってから消す
        if ~isempty(fig) && isvalid(fig), delete(fig); end
        if fid >= 0, try, fclose(fid); catch, end, end
    end
end

function f = osHash(file)
% OS の道具で SHA-256 を計算する。使えなければ [] (呼び出し側がページで計算する)
f = [];
d = dir(file);
if isempty(d) || d.bytes == 0, return; end          % 空のファイルは certutil が失敗するので、ページで
if ispc, cmd = sprintf('certutil -hashfile "%s" SHA256', file);
elseif ismac, cmd = sprintf('shasum -a 256 "%s"', file);
else, cmd = sprintf('sha256sum "%s"', file);
end
try
    [st, out] = system(cmd);
    if st ~= 0, return; end
    L = regexprep(splitlines(string(out)), "\s", "");   % 古い certutil は 2 桁ごとに空白を入れる
    if ~ispc, L = extractBefore(L(strlength(L) >= 64), 65); end
    h = L(~cellfun(@isempty, regexp(cellstr(L), '^[0-9a-fA-F]{64}$', 'once')));
    if numel(h) ~= 1, return; end
    f = struct(size=d.bytes, sha256=lower(h));
catch
end
end
