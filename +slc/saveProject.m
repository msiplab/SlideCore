function saveProject(file, cfg)
% SAVEPROJECT  設定を project.json に保存する (UTF-8)
%
%   slc.saveProject("project.json", cfg)
%
%   ファイルやフォルダの項目 (…File / …Dir) が project.json と同じフォルダの下にあれば、相対パスで書く
%   (リポジトリや共有フォルダに置いた設定が、別の PC でもそのまま使える。loadProject が元に戻す)。
%   ファイルにあって cfg に無い項目 (もう一方のアプリの設定) はそのまま残す (0.3.1。前は消えていた)。

file = string(file);
base = string(fileparts(slc.toAbs(file)));
names = fieldnames(cfg);
for k = 1:numel(names)
    n = names{k};
    v = cfg.(n);
    if endsWith(string(n), ["File", "Dir"]) && isstring(v) && isscalar(v) && strlength(v) > 0 && strlength(base) > 0
        prefix = base + filesep;
        if startsWith(v, prefix) && strlength(v) > strlength(prefix)
            cfg.(n) = extractAfter(v, strlength(prefix));
        end
    end
end
% 同じ project.json を両方のアプリ (AnimatedSlide / VoicedSlide) で使うので、こちらの cfg に無い項目 (相手のアプリの設定) は残す
if isfile(file)
    try
        old = jsondecode(slc.readText(file));
        if isstruct(old)
            for f = string(fieldnames(old))'
                if ~isfield(cfg, f), cfg.(f) = old.(f); end
            end
        end
    catch
    end
end
txt = jsonencode(cfg, PrettyPrint=true);
fid = fopen(file, "w", "n", "UTF-8");
if fid < 0, error(slc.tr("ファイルを書き込めません: %s"), file); end
c = onCleanup(@() fclose(fid));
fprintf(fid, "%s", txt);
end
