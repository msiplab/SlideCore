function lang = uiLang(newLang)
% UILANG  画面の言語 ("ja" / "en")。slc.tr がこれに合わせて訳す
%
%   lang = slc.uiLang()        % 今の画面の言語 (既定 "ja")
%   slc.uiLang("en")           % 英語にする (アプリは起動するときに、getpref("VoicedSlide", "uiLang") で決める)
%   画面の言語は MATLAB を通して 1 つ。アプリを開き直すと反映する。

persistent current
if isempty(current), current = "ja"; end
if nargin > 0
    newLang = string(newLang);
    if ~ismember(newLang, ["ja", "en"]), newLang = "ja"; end
    current = newLang;
end
lang = current;
end
