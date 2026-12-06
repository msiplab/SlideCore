function [pubFile, privFile, fingerprint] = signKeys(folder, name, opts)
% SIGNKEYS  書き出したファイルに署名するための鍵の組を作って保存する (作者が 1 回だけ)
%
%   [pubFile, privFile, fingerprint] = slc.signKeys(folder, "muramatsu", Author="Shogo Muramatsu")
%   … = slc.signKeys(folder, "muramatsu", Author="…", Passphrase="合言葉")     % 秘密鍵を合言葉で包む
%
%   <name>_sign_public.json  … 公開の鍵。配ってよい (中の指紋 fingerprint を、公式の場所に載せる)
%   <name>_sign_private.json … 秘密の鍵。作者だけが持つ (資料・共有フォルダ・git に入れない。Linux・macOS では 600)
%   鍵は ECDSA P-256 (resources/slc-sign.html)。指紋は公開鍵の SHA-256 の先頭 16 バイト (XXXX-XXXX-… の 8 組)。
%   受け取った人は、指紋が公式の場所のものと同じかで、本人の鍵かを確かめる (slc.verifyFile か、slc-sign.html をブラウザで)。
%   同じ名前の秘密鍵があれば上書きしない (前の鍵で署名したものを確かめられなくなるわけではないが、指紋が変わる)。

arguments
    folder (1,1) string
    name (1,1) string = "author"
    opts.Author (1,1) string = ""
    opts.Passphrase (1,1) string = ""
    opts.Iterations (1,1) double = 200000
end
base = fullfile(folder, regexprep(name, "[^\w.-]", "_"));
pubFile = base + "_sign_public.json";
privFile = base + "_sign_private.json";
if isfile(privFile), error("slc:signKeys", "%s", sprintf(slc.tr("同じ名前の秘密鍵があります (上書きしません): %s"), privFile)); end
if ~isfolder(folder), mkdir(folder); end
k = slc.signRun("makeKeys", struct(author=opts.Author, pass=opts.Passphrase, iter=opts.Iterations));
writeText(pubFile, jsonencode(k.pub, PrettyPrint=true));
writeText(privFile, jsonencode(k.priv, PrettyPrint=true));
if ~ispc, system(sprintf('chmod 600 "%s"', privFile)); end
fingerprint = string(k.pub.fingerprint);
end

function writeText(f, txt)
fid = fopen(f, "w", "n", "UTF-8");
if fid < 0, error("slc:signWrite", "%s", sprintf(slc.tr("書けません: %s"), f)); end
fwrite(fid, unicode2native(char(txt), "UTF-8"));
fclose(fid);
end
