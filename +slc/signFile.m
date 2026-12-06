function sigFile = signFile(file, privFile, opts)
% SIGNFILE  書き出したファイルに作者の署名を付ける (横に <ファイル名>.slcsig を作る)
%
%   sigFile = slc.signFile("講義.pdf", privFile)
%   sigFile = slc.signFile("講義.html", privFile, Passphrase="合言葉", App="AnimatedSlide 1.0.0")
%
%   元のファイルは変えない。.slcsig は JSON (ファイルの大きさと SHA-256・名前・日時・アプリ・公開鍵・署名)。ファイルといっしょに配る。
%   受け取った人は、slc.verifyFile か、resources/slc-sign.html (ブラウザで開く 1 枚のページ) で確かめる。
%   守れるのは「この鍵の持ち主が書き出したもので、1 バイトも書き換えられていない」こと。本人の鍵かどうかは、
%   指紋 (slc.signKeys が返す。公式の場所に載せておく) で確かめる。署名の無い偽物が出回ること自体は止められない。
%   名前 (Author) は、既定では鍵を作ったときのもの。ファイルの名前は署名に入れない (名前を変えても確かめられる)。

arguments
    file (1,1) string
    privFile (1,1) string
    opts.Passphrase (1,1) string = ""
    opts.App (1,1) string = ""
    opts.Author (1,1) string = ""
    opts.Out (1,1) string = ""
end
if ~isfile(file), error("slc:signRead", "%s", sprintf(slc.tr("読めません: %s"), file)); end
if ~isfile(privFile), error("slc:signKey", "%s", sprintf(slc.tr("署名の秘密鍵がありません: %s"), privFile)); end
try, priv = jsondecode(fileread(privFile, Encoding="UTF-8")); catch, priv = []; end
if ~isstruct(priv) || ~isfield(priv, "type") || string(priv.type) ~= "slc-sign-private-key"
    error("slc:signKey", "%s", slc.tr("署名の秘密鍵として読めません"));
end
[~, n, e] = fileparts(file);
meta = struct(file=n + e, size=0, sha256="", author=opts.Author, app=opts.App, ...
    signedAt=string(datetime("now", TimeZone="UTC", Format="yyyy-MM-dd'T'HH:mm:ss'Z'")));
s = slc.signRun("sign", struct(meta=meta, priv=priv, pass=opts.Passphrase), File=file);
s.size = uint64(s.size);                            % 整数のまま書く (小数の形 1.2E+6 にしない)
sigFile = opts.Out;
if strlength(sigFile) == 0, sigFile = file + ".slcsig"; end
fid = fopen(sigFile, "w", "n", "UTF-8");
if fid < 0, error("slc:signWrite", "%s", sprintf(slc.tr("書けません: %s"), sigFile)); end
fwrite(fid, unicode2native(char(jsonencode(s, PrettyPrint=true)), "UTF-8"));
fclose(fid);
end
