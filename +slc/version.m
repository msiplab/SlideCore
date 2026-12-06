function v = version()
% VERSION  SlideCore のバージョン
%
%   v = slc.version()    % 例: "1.0.0 (2026-12-06)"
%   SlideCore は VoicedSlide・AnimatedSlide・RefactoredSlide が共通に使う部品 (台本・tex・PDF と指し棒の位置・声の合成・聞き取り・設定)。
%   変更を公開するたびに上げ、README.md と CHANGELOG.md も同じ表記にする。各アプリの setup が下限を確かめる。

v = "1.0.0 (2026-12-06)";
end
