function n = ttsJobs(cfg)
% TTSJOBS  この音声合成の設定で、同時にいくつ合成してよいか (slc.runParallel で並べる数)
%
%   n = slc.ttsJobs(cfg)      % 1 なら並べない (今までどおり 1 行ずつ)
%
%   並べてよいのは、1 行ごとに外のプログラムを起動するエンジンだけ (起動の手間が重なって速くなる。
%   Windows の ARM の上の x64 の MATLAB で、pyopenjtalk の 6 行が 17 秒 → 7 秒。2026-10-27):
%     pyopenjtalk・command・winrt … CPU のコアの半分まで (最大 6)
%     kokoro                       … 2 (モデルが大きく、1 つでメモリを多く使う)
%     windows (System.Speech)      … 1 (MATLAB の中の .NET。背景のスレッドでは使えない)
%     sovits・sbv2・クラウド       … 1 (GPU・サーバー・利用の上限)

e = "";
if isfield(cfg, "ttsEngine"), e = string(cfg.ttsEngine); end
cores = feature("numcores");
switch e
    case {"pyopenjtalk", "command", "winrt"}
        n = min(6, max(1, floor(cores / 2)));
    case "kokoro"
        n = min(2, cores);
    otherwise
        n = 1;
end
end
