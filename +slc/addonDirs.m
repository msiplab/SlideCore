function d = addonDirs(kind, app)
% ADDONDIRS  アドオンが足すフォルダ (characters・plugins・latex)
%
%   d = slc.addonDirs("characters", "AnimatedSlide")   % string の列。あるものだけ、アドオンの順
%   d = slc.addonDirs("latex")                          % app を省くと、使えるアドオンすべて
%
%   アプリは、利用者のフォルダ (asl.userCharactersDir など) と同じ扱いでここを見る。

arguments
    kind (1, 1) string {mustBeMember(kind, ["characters", "plugins", "latex"])}
    app (1, 1) string = ""
end
A = slc.addons(App=app);
d = strings(0, 1);
for a = A(:)'
    f = string(fullfile(a.folder, kind));
    if isfolder(f), d(end+1, 1) = f; end %#ok<AGROW>
end
end
