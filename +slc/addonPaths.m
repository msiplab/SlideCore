function p = addonPaths(newPaths)
% ADDONPATHS  登録したアドオンのフォルダ (3 つのアプリで共通)
%
%   p = slc.addonPaths()           % string の列。登録した順
%   slc.addonPaths(["D:\addons\mylab"]) % 書き換える (アプリの［アドオン］の画面が使う。ふつうは slc.addAddon / slc.removeAddon)
%
%   登録は MATLAB の設定 (getpref("SlideCore", "addons")) に覚えるので、1 つのアプリで足せば
%   VoicedSlide・AnimatedSlide・RefactoredSlide のどれでも使える。
%   環境変数 SLC_ADDONS (区切りは pathsep) があれば、設定の代わりにそれを使う (テスト用。書き換えはできない)。
%   環境変数 SLC_ADDONS_GROUP があれば、設定のグループの名前をそれにする (テストで利用者の登録を変えないため)。
%   ほかに slc.userAddonsDir() の下のフォルダ (［取り込む…］で入れたもの) も、登録しなくても使われる (slc.addons)。

env = string(getenv("SLC_ADDONS"));
grp = string(getenv("SLC_ADDONS_GROUP")); if strlength(grp) == 0, grp = "SlideCore"; end
if nargin == 0
    if strlength(env) > 0
        p = split(env, pathsep);
    else
        p = strings(0, 1);
        if ispref(grp, "addons"), p = string(getpref(grp, "addons")); end   % getpref(…, 既定値) は無ければ書いてしまうので使わない
    end
    p = p(strlength(p) > 0);
    p = p(:);
    return
end
if strlength(env) > 0, error("slc:addonEnv", slc.tr("環境変数 SLC_ADDONS があるので、アドオンの登録は変えられません")); end
newPaths = string(newPaths);
newPaths = unique(newPaths(strlength(newPaths) > 0), "stable");
setpref(grp, "addons", newPaths(:));
p = newPaths(:);
end
