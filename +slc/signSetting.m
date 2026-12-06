function s = signSetting(opts)
% SIGNSETTING  書き出したファイルに署名を付けるかどうかと、使う鍵 (この PC の設定。3 つのアプリで共通)
%
%   s = slc.signSetting()                               % 読む
%   s = slc.signSetting(Enabled=true, KeyFile=privFile) % 変える (アプリの［署名…］の窓が使う)
%
%   s.enabled     … 書き出しに署名を付ける
%   s.keyFile     … 秘密の鍵のファイル (slc.signKeys が作る …_sign_private.json)
%   s.hasKey      … 鍵のファイルがあって読める
%   s.fingerprint・s.author … 鍵の指紋と名前。s.wrapped … 合言葉で包んである
%   プロジェクトには入れない (鍵の場所は人ごとに違い、プロジェクトのファイルは人に渡すため)。MATLAB の設定
%   (getpref("SlideCore", "signEnabled" / "signKeyFile")) に覚える。環境変数 SLC_SIGN_GROUP があれば、設定のグループの名前を
%   それにする (テストで利用者の設定を変えないため)。

arguments
    opts.Enabled logical {mustBeScalarOrEmpty} = logical.empty
    opts.KeyFile string {mustBeScalarOrEmpty} = string.empty
end
grp = string(getenv("SLC_SIGN_GROUP")); if strlength(grp) == 0, grp = "SlideCore"; end
if ~isempty(opts.Enabled), setpref(grp, "signEnabled", opts.Enabled); end
if ~isempty(opts.KeyFile), setpref(grp, "signKeyFile", char(opts.KeyFile)); end
s = struct(enabled=false, keyFile="", hasKey=false, fingerprint="", author="", wrapped=false);
if ispref(grp, "signEnabled"), s.enabled = logical(getpref(grp, "signEnabled")); end   % getpref(…, 既定値) は無ければ書いてしまうので使わない
if ispref(grp, "signKeyFile"), s.keyFile = string(getpref(grp, "signKeyFile")); end
if strlength(s.keyFile) > 0 && isfile(s.keyFile)
    try
        k = jsondecode(fileread(s.keyFile, Encoding="UTF-8"));
        if string(k.type) == "slc-sign-private-key"
            s.hasKey = true; s.fingerprint = string(k.fingerprint); s.author = string(k.author); s.wrapped = isfield(k, "enc");
        end
    catch
    end
end
end
