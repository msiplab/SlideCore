function v = addonSetting(app, name, default)
% ADDONSETTING  アドオンの settings.json にある設定の値
%
%   v = slc.addonSetting("AnimatedSlide", "shareLink", "")
%
%   settings.json は {"<アプリ名>": {"<名前>": 値}, "*": {"<名前>": 値}}。アプリ名の方を "*" より先に見る。
%   使えるアドオンを順に見て、最初に見つかった値を返す。どこにもなければ default。

arguments
    app (1, 1) string
    name (1, 1) string
    default = ""
end
v = default;
for a = slc.addons(App=app)'
    f = fullfile(a.folder, "settings.json");
    if ~isfile(f), continue; end
    try
        s = jsondecode(slc.readText(f));
    catch err
        warning("slc:addonSettings", "%s", sprintf(slc.tr("アドオン %s の settings.json を読めません: %s"), a.id, err.message)); continue
    end
    for grp = [app, "x_"]                    % jsondecode は "*" を x_ にする
        if isfield(s, grp) && isstruct(s.(grp)) && isfield(s.(grp), name)
            v = s.(grp).(name);
            if ischar(v) || iscellstr(v), v = string(v); end   % 文字は string で返す
            return
        end
    end
end
end
