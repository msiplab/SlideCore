function r = coreRoot()
% COREROOT  SlideCore のフォルダ (+slc・latex・tools・resources のある所)
%
%   r = slc.coreRoot()
%
%   データのファイル (latex/s2vnarration.sty・tools/*.py・resources/i18n_en.csv・+slc/winrtTts.ps1) はここから引く。
%   MATLAB では +slc の 1 つ上。単独アプリ (MATLAB Compiler) では置き場所が違うので slc.deployedRoot で探す。

persistent cache
if isempty(cache)
    cache = slc.deployedRoot(fullfile("latex", "s2vnarration.sty"), string(fileparts(fileparts(mfilename("fullpath")))));
end
r = cache;
end
