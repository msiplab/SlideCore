function r = verifyFile(file, sigFile, opts)
% VERIFYFILE  ファイルの署名 (.slcsig) を確かめる
%
%   r = slc.verifyFile("講義.pdf")                          % 横の 講義.pdf.slcsig で
%   r = slc.verifyFile("講義.pdf", "講義.pdf.slcsig", Key="8542-6F1D-…")     % 鍵の指紋も比べる
%   r = slc.verifyFile("講義.pdf", Key="muramatsu_sign_public.json")        % 公開鍵のファイルの指紋と比べる
%
%   r.ok          … 署名が正しく、ファイルが書き換えられていない (Key を渡したときは、鍵も同じ)
%   r.reason      … "" / "nosig" (署名のファイルが無い) / "format" (読めない) / "signature" (署名のファイルが書き換えられた) /
%                    "size"・"hash" (ファイルが違う) / "key" (別の鍵の署名)
%   r.keyMatch    … Key と同じ鍵か (Key を渡さなければ [])
%   r.fingerprint … 署名した鍵の指紋。Key を渡さないときは、これを公式の場所の指紋と見比べる
%   r.author・r.signedAt・r.app・r.file … 署名した人が書いた名前・日時・アプリ・そのときのファイル名 (本人の証明にはならない)
%   同じ確かめは、resources/slc-sign.html をブラウザで開いてもできる (MATLAB の無い人)。

arguments
    file (1,1) string
    sigFile (1,1) string = ""
    opts.Key (1,1) string = ""
end
if strlength(sigFile) == 0, sigFile = file + ".slcsig"; end
if ~isfile(file), error("slc:signRead", "%s", sprintf(slc.tr("読めません: %s"), file)); end
r = struct(ok=false, reason="nosig", keyMatch=[], fingerprint="", author="", app="", signedAt="", file="");
if ~isfile(sigFile), return; end
expect = opts.Key;
if strlength(expect) > 0 && isfile(expect)
    try, k = jsondecode(fileread(expect, Encoding="UTF-8")); expect = string(k.fingerprint);
    catch, error("slc:signKey", "%s", sprintf(slc.tr("公開鍵のファイルとして読めません: %s"), opts.Key)); end
end
x = slc.signRun("verify", struct(sig=string(fileread(sigFile, Encoding="UTF-8")), expect=expect), File=file);
r.ok = logical(x.ok); r.reason = string(x.reason);
if ~isempty(x.keyMatch), r.keyMatch = logical(x.keyMatch); end
for f = ["fingerprint", "author", "app", "signedAt", "file"], r.(f) = string(x.(f)); end
end
