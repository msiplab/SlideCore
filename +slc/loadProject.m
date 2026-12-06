function cfg = loadProject(file, base)
% LOADPROJECT  project.json から設定を読み込む (足りない項目は既定値)
%
%   cfg = slc.loadProject("project.json")                          % SlideCore の項目だけ
%   cfg = slc.loadProject("project.json", asl.defaultConfig())     % アプリの既定値を渡す (その名前だけ読む。知らない項目は捨てる)
%
%   ファイルやフォルダの項目 (…File / …Dir) が相対パスなら、project.json のあるフォルダから解決する
%   (リポジトリに入れたチュートリアルの設定を、どの PC でもそのまま使えるように。saveProject はその逆)。

arguments
    file string
    base struct = slc.defaultConfig()
end
cfg = base;
s = jsondecode(slc.readText(file));
base = string(fileparts(slc.toAbs(file)));
names = fieldnames(cfg);
for k = 1:numel(names)
    n = names{k};
    if isfield(s, n)
        if isstring(cfg.(n)), cfg.(n) = string(s.(n)); else, cfg.(n) = s.(n); end
        if isPathField(n) && isstring(cfg.(n)) && strlength(cfg.(n)) > 0 && ~isAbsolute(cfg.(n))
            cfg.(n) = string(fullfile(base, cfg.(n)));
        end
    end
end
end

function tf = isPathField(n)
tf = endsWith(string(n), ["File", "Dir"]);
end

function tf = isAbsolute(p)
tf = ~isempty(regexp(p, '^([A-Za-z]:[\\/]|[\\/])', "once"));
end
