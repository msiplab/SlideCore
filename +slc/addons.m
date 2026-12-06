function A = addons(opts)
% ADDONS  使えるアドオンの一覧
%
%   A = slc.addons()                       % 構造体の列: id, name, version, description, folder, apps, provides, ok, problem, manifest
%   A = slc.addons(App="AnimatedSlide")    % そのアプリに使えるもの (ok = true で、apps にそのアプリか "*" を含む) だけ
%   A = slc.addons(Refresh=true)           % 読み直す (登録を変えた後。slc.addAddon / removeAddon は自分で読み直す)
%   A = slc.addons(All=true)               % 使えないもの (ok = false、problem に理由) も含める (アドオンの画面の一覧)
%
%   アドオンは、目印のファイル slideaddon.json を持つフォルダ。アプリに次のものを足す (どれも任意):
%     characters/<id>/   … キャラクター (AnimatedSlide。character.json。利用者のキャラクターと同じ扱い)
%     plugins/<id>/      … プラグイン (AnimatedSlide。plugin.json。利用者のプラグインと同じ扱い: ページの JS・CSS は使わない、
%                          MATLAB のコードは初めて使うときにアプリが確かめる)
%     latex/             … TeX の検索先 (slc.compileTex が TEXINPUTS に足す。beamer のテーマ・sty)
%     settings.json      … 設定の値 ({"AnimatedSlide": {"shareLink": "…"}, "*": {…}}。slc.addonSetting)
%   場所: 登録したフォルダ (slc.addonPaths) → slc.userAddonsDir() の下のフォルダ。同じ id は先のものを使う。
%   作り方は SlideCore の ADDONS.md、ひな形は slc.newAddon。
%
%   slideaddon.json:
%     {"id": "mylab", "name": "研究室のアドオン", "nameEn": "My lab add-on", "version": "1.0.0",
%      "description": "…", "apps": ["AnimatedSlide", "VoicedSlide"], "minCore": "0.19.0"}
%   id は英字で始まる英数字・-・_ (フォルダの名前と違ってもよい)。apps を省くか "*" ならすべてのアプリ。

arguments
    opts.App string = ""
    opts.Refresh logical = false
    opts.All logical = false
end
persistent cache key
k = strjoin([slc.addonPaths(); slc.userAddonsDir(); slc.uiLang()], pathsep);
if isempty(cache) || opts.Refresh || ~isequal(key, k)
    cache = scan(); key = k;
end
A = cache;
if ~opts.All, A = A([A.ok]); end
if strlength(opts.App) > 0
    A = A(arrayfun(@(a) any(a.apps == "*" | a.apps == opts.App), A));
end
end

function A = scan()
A = repmat(struct(id="", name="", version="", description="", folder="", apps=strings(1, 0), provides=strings(1, 0), ...
    ok=false, problem="", manifest=struct()), 0, 1);
folders = slc.addonPaths();
ud = slc.userAddonsDir();
if isfolder(ud)
    d = dir(ud);
    d = d([d.isdir] & ~startsWith({d.name}, "."));
    folders = [folders; string(fullfile(ud, {d.name}'))];
end
for f = folders(:)'
    a = A([]); a(1).folder = f; a.ok = false; a.apps = strings(1, 0); a.provides = strings(1, 0); a.manifest = struct();
    [~, nm] = fileparts(f); a.id = string(nm); a.name = a.id; a.version = ""; a.description = ""; a.problem = "";
    mf = fullfile(f, "slideaddon.json");
    if ~isfolder(f)
        a.problem = slc.tr("フォルダがありません");
    elseif ~isfile(mf)
        a.problem = slc.tr("slideaddon.json がありません");
    else
        try
            m = jsondecode(slc.readText(mf));
            a.manifest = m;
            a = fill(a, m);
        catch err
            a.problem = sprintf(slc.tr("slideaddon.json を読めません: %s"), err.message);
        end
    end
    if a.problem == "" && any(string({A.id}) == a.id)
        a.problem = sprintf(slc.tr("同じ id (%s) のアドオンが先にあります"), a.id);
    end
    a.ok = a.problem == "";
    A(end+1, 1) = a; %#ok<AGROW>
end
end

function a = fill(a, m)
if ~isfield(m, "id") || isempty(regexp(string(m.id), '^[A-Za-z][A-Za-z0-9_-]*$', "once"))
    a.problem = slc.tr("slideaddon.json の id がないか、使えない文字があります (英字で始まる英数字・-・_)"); return
end
a.id = string(m.id);
a.name = a.id;
if isfield(m, "name") && strlength(string(m.name)) > 0, a.name = string(m.name); end
if slc.uiLang() == "en" && isfield(m, "nameEn") && strlength(string(m.nameEn)) > 0, a.name = string(m.nameEn); end
if isfield(m, "version"), a.version = string(m.version); end
if isfield(m, "description"), a.description = string(m.description); end
if slc.uiLang() == "en" && isfield(m, "descriptionEn"), a.description = string(m.descriptionEn); end
a.apps = "*";
if isfield(m, "apps") && ~isempty(m.apps), a.apps = reshape(string(m.apps), 1, []); end
kinds = ["characters", "plugins", "latex"];
a.provides = kinds(arrayfun(@(k) isfolder(fullfile(a.folder, k)), kinds));
if isfile(fullfile(a.folder, "settings.json")), a.provides(end+1) = "settings"; end
if isfield(m, "minCore") && verNum(string(m.minCore)) > verNum(slc.version())
    a.problem = sprintf(slc.tr("SlideCore %s 以上が要ります (今は %s)"), string(m.minCore), extractBefore(slc.version() + " ", " "));
end
end

function n = verNum(v)
t = double(string(regexp(v, '\d+', "match")));
t(end+1:3) = 0;
n = t(1:3) * [1e6; 1e3; 1];
end
