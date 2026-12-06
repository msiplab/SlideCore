function [sigFiles, msgs] = signOutputs(files, opts)
% SIGNOUTPUTS  書き出したファイルに、設定の鍵で署名を付ける (アプリが書き出しの最後に呼ぶ)
%
%   [sigFiles, msgs] = slc.signOutputs(files, App="AnimatedSlide 1.0.0", Parent=fig)
%
%   設定 (slc.signSetting) で署名が切ってあれば何もしない。入っていれば、ファイルごとに横へ <名前>.slcsig を作る (slc.signFile)。
%   鍵が合言葉で包んであれば 1 回だけ聞く (slc.askPassphrase)。聞いた合言葉は、MATLAB を閉じるまでこの関数が覚える
%   (ファイルには書かない。slc.signOutputs("forget") で忘れる)。Passphrase を渡せば聞かない (窓の無いスクリプト用)。
%   書き出しそのものは止めない: 鍵が無い・合言葉をやめた・失敗したときは、msgs に理由を返すだけ。
%   無いファイル・フォルダ・.slcsig は飛ばす。

arguments
    files string = strings(0, 1)
    opts.App (1,1) string = ""
    opts.Parent = []
    opts.Passphrase (1,1) string = ""
end
persistent memo                                    % 指紋 → 合言葉 (この MATLAB の間だけ)
if isempty(memo), memo = dictionary(string.empty, string.empty); end
sigFiles = strings(0, 1); msgs = strings(0, 1);
if isscalar(files) && files == "forget", memo = dictionary(string.empty, string.empty); return; end
s = slc.signSetting();
if ~s.enabled, return; end
files = files(:);
files = files(isfile(files) & ~endsWith(files, ".slcsig", IgnoreCase=true));
if isempty(files), return; end
if ~s.hasKey
    msgs = slc.tr("署名を付けられませんでした: 署名の鍵がありません (［署名…］で鍵を作るか選んでください)");
    return
end
pass = opts.Passphrase;
if s.wrapped && strlength(pass) == 0
    if isKey(memo, s.fingerprint), pass = memo(s.fingerprint);
    else
        pass = slc.askPassphrase(opts.Parent, sprintf(slc.tr("署名の鍵の合言葉を入れてください (%s)"), s.author), Title=slc.tr("署名"));
        if strlength(pass) == 0
            msgs = slc.tr("署名を付けませんでした (合言葉を入れなかったため)");
            return
        end
    end
end
for f = files'
    try
        sigFiles(end + 1, 1) = slc.signFile(f, s.keyFile, Passphrase=pass, App=opts.App); %#ok<AGROW>
        if s.wrapped, memo(s.fingerprint) = pass; end
    catch err
        if err.identifier == "slc:signPass" && isKey(memo, s.fingerprint), memo(s.fingerprint) = []; end
        msgs(end + 1, 1) = sprintf(slc.tr("署名を付けられませんでした: %s (%s)"), f, err.message); %#ok<AGROW>
        if err.identifier == "slc:signPass" || err.identifier == "slc:signKey", break; end   % 残りも同じ理由で失敗する
    end
end
if ~isempty(sigFiles)
    msgs = [sprintf(slc.tr("署名を付けました (%d 個。鍵の指紋 %s)。.slcsig をファイルといっしょに配ってください"), numel(sigFiles), s.fingerprint); msgs];
end
end
