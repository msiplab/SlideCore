function cryptFile(mode, in, out, opts)
% CRYPTFILE  ファイルを合言葉で暗号化する・開く (学習用の声を USB メモリなどで運ぶとき。VoicedSlide の書き出し・取り込み)
%
%   slc.cryptFile("encrypt", "voice.zip", "voice.s2vtrain", Passphrase="合言葉")
%   slc.cryptFile("decrypt", "voice.s2vtrain", "voice.zip", Passphrase="合言葉")
%
%   暗号: 合言葉 → PBKDF2-SHA256 (salt 16 バイト・20 万回) → AES-256-GCM。MATLAB に Java が無くても動くように、見えない uihtml
%   (resources/slc-crypt.html。Chromium の WebCrypto) で暗号化する。ネットワークには何も送らない。
%   形: 1 行目 "SLCENC1"、2 行目 見出しの JSON {v, kdf, iter, salt, nonce, chunk} (ASCII)、続けて区切りごとに
%   [長さ 4 バイト (big endian)][暗号文 + 認証タグ 16 バイト]。区切りの番号と「最後か」を AAD に入れるので、
%   並べ替え・切り詰め・1 バイトの書き換えも開けなくなる。合言葉が違うときも同じく slc:cryptAuth。
%   書き出したファイルは Linux・macOS では本人だけが読める (600)。失敗したら途中のファイルは残さない。
%   後始末は try / catch で行う (uihtml の HTMLEventReceivedFcn に入れ子の関数を渡すと、その関数の作業領域が残り、
%   onCleanup が呼ばれず見えない窓が溜まった)。

arguments
    mode (1,1) string {mustBeMember(mode, ["encrypt", "decrypt"])}
    in (1,1) string
    out (1,1) string
    opts.Passphrase (1,1) string
    opts.ChunkSize (1,1) double = 4 * 2^20
    opts.Iterations (1,1) double = 200000
end
if strlength(opts.Passphrase) == 0, error("slc:cryptPass", "%s", slc.tr("合言葉がありません")); end
st = struct(loaded=false, ready=false, done=false, data="", error="");
fin = -1; fout = -1; fig = []; h = [];
tmp = out + ".part";                               % 途中で失敗したら消す (開けなかった中身を残さない)
try
    fin = fopen(in, "r");
    if fin < 0, error("slc:cryptRead", "%s", sprintf(slc.tr("読めません: %s"), in)); end
    if mode == "encrypt"
        salt = randi([0 255], 1, 16, "uint8"); nonce = randi([0 255], 1, 8, "uint8");
        head = string(jsonencode(struct(v=1, kdf="PBKDF2-SHA256", iter=opts.Iterations, salt=b64(salt), ...
            nonce=b64(nonce), chunk=opts.ChunkSize)));        % ASCII だけ (AAD に入れるので、どの PC でも同じバイトに読める)
    else
        magic = fgetl(fin); raw = fgetl(fin);      % 見出しの JSON (改行まで。ASCII だけ)
        if ~ischar(magic) || string(magic) ~= "SLCENC1" || ~ischar(raw)
            error("slc:cryptFormat", "%s", sprintf(slc.tr("暗号化したファイルではありません: %s"), in));
        end
        head = string(raw);
        hd = jsondecode(head);
        salt = matlab.net.base64decode(hd.salt); nonce = matlab.net.base64decode(hd.nonce); opts.Iterations = hd.iter;
    end

    fig = uifigure(Visible="off", Name="slc crypt");
    h = uihtml(fig, HTMLSource=fullfile(slc.coreRoot(), "resources", "slc-crypt.html"), HTMLEventReceivedFcn=@onEvent);
    waitFor("loaded", 30);
    sendEventToHTMLSource(h, "key", struct(pass=opts.Passphrase, head=head, salt=b64(salt), nonce=b64(nonce), iter=opts.Iterations));
    waitFor("ready", 60);
    if strlength(st.error) > 0, error("slc:crypt", "%s", st.error); end

    fout = fopen(tmp, "w");
    if fout < 0, error("slc:cryptWrite", "%s", sprintf(slc.tr("書けません: %s"), out)); end
    if mode == "encrypt"
        fwrite(fout, unicode2native(char("SLCENC1" + newline + head + newline), "UTF-8"));
        nChunks = max(1, ceil(dir(in).bytes / opts.ChunkSize));
        for i = 0:nChunks - 1
            c = run("encrypt", i, i == nChunks - 1, fread(fin, opts.ChunkSize, "*uint8")');
            fwrite(fout, len32(numel(c))); fwrite(fout, c);
        end
    else
        i = 0; sawLast = false;
        while true
            n = fread(fin, 4, "*uint8")';
            if isempty(n), break; end
            if sawLast || numel(n) < 4, authError(); end
            m = sum(double(n) .* 2.^[24 16 8 0]);
            c = fread(fin, m, "*uint8")';
            if numel(c) < m, authError(); end
            last = atEnd(fin);
            fwrite(fout, run("decrypt", i, last, c));
            sawLast = last; i = i + 1;
        end
        if ~sawLast, authError(); end
    end
    fclose(fout); fout = -1;
    if isfile(out), delete(out); end
    movefile(tmp, out);
    if ~ispc, system(sprintf('chmod 600 "%s"', out)); end
catch err
    cleanup();
    rethrow(err);
end
cleanup();

    function y = run(m, i, last, x)
        st.done = false; st.data = ""; st.error = "";
        sendEventToHTMLSource(h, "chunk", struct(mode=m, i=i, last=last, data=b64(x)));
        waitFor("done", 120);
        if strlength(st.error) > 0, authError(); end
        y = uint8([]);
        if strlength(st.data) > 0, y = matlab.net.base64decode(char(st.data)); end
    end
    function onEvent(~, e)
        d = e.HTMLEventData;
        switch string(e.HTMLEventName)
            case "loaded", st.loaded = true;
            case "ready"
                if ~d.ok, st.error = string(d.error); end
                st.ready = true;
            case "chunk", st.data = string(d.data); st.error = string(d.error); st.done = true;
        end
    end
    function waitFor(flag, sec)
        t0 = tic;
        while ~st.(flag)                           % 無名関数は st の写しを持つので、入れ子の関数で読む
            if toc(t0) > sec, error("slc:crypt", "%s", slc.tr("暗号の処理が終わりません")); end
            pause(0.02);
        end
    end
    function cleanup()
        if ~isempty(h) && isvalid(h), h.HTMLEventReceivedFcn = []; end   % 入れ子の関数への参照を切ってから消す
        if ~isempty(fig) && isvalid(fig), delete(fig); end
        if fin >= 0, try, fclose(fin); catch, end, end
        if fout >= 0, try, fclose(fout); catch, end, end
        if isfile(tmp), delete(tmp); end
    end
end

function authError()
error("slc:cryptAuth", "%s", slc.tr("合言葉が違うか、ファイルが壊れています"));
end

function tf = atEnd(fid)
% もう区切りが無いか (feof は読もうとするまで立たないので 1 バイト覗く)
pos = ftell(fid);
tf = isempty(fread(fid, 1, "*uint8"));
fseek(fid, pos, "bof");
end

function s = b64(u)
if isempty(u), s = ""; return; end                 % 空のファイル
s = string(matlab.net.base64encode(uint8(u)));
end

function b = len32(n)
b = uint8([bitshift(n, -24), bitand(bitshift(n, -16), 255), bitand(bitshift(n, -8), 255), bitand(n, 255)]);
end
