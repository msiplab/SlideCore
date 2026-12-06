function f = takeFile(takesDir, k)
% TAKEFILE  アフレコの吹き込み (VoicedSlide の自分の声) のファイルの場所 (スライド k)
%
%   f = slc.takeFile("<出力先>/takes", k)
%   f.wav / f.clicks / f.prevWav / f.prevClicks  (<takesDir>/slideNN.wav, slideNN_clicks.csv (time, x, y), *_prev*)
%   VoicedSlide が吹き込みを保存する場所。AnimatedSlide も同じ場所を読む (代理モードの声を吹き込みにするとき)。

b = fullfile(takesDir, sprintf("slide%02d", k));
f = struct(wav=b + ".wav", clicks=b + "_clicks.csv", prevWav=b + "_prev.wav", prevClicks=b + "_prev_clicks.csv");
end
