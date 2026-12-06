function [bad, notes] = checkPublic(repo, opts)
% CHECKPUBLIC  公開のリポジトリに入れてはいけないものが無いか調べる (コミットの前に)
%
%   checkPublic("../AnimatedSlide")            % 見つけたら表示して、エラー (slc:checkPublic)
%   [bad, notes] = checkPublic(repo, Error=false)
%
%   調べるのは git に入るファイル (追跡しているものと、.gitignore で除いていない新しいもの)。
%   bad (見つけたら止める):
%     - ファイルの名前: CLAUDE.md・CLAUDE.local.md、似顔絵 (presenter_muramatsu)、学習用の声の書き出し (.s2vtrain)
%     - 文字のファイルの中: MATLAB Drive の共有リンク、研究室の共有フォルダ・伝言の箱の名前 (限定情報は SlideLab に)
%     - .aslpres (zip) の中の名前と文字のファイル
%   notes (知らせるだけ): 文字のファイルの中の「先生の」「伝言」 (経緯は研究室のアドオン SlideLab の CLAUDE.md に書く)
%   非公開のものは研究室のアドオン (SlideCore の ADDONS.md) に入れる。

arguments
    repo (1, 1) string = string(pwd)
    opts.Error (1, 1) logical = true
end
if startsWith(repo, "~"), repo = string(getenv("HOME")) + extractAfter(repo, 1); end
repo = string(slc.toAbs(repo));
[st, out] = system(sprintf('git -C "%s" ls-files --cached --others --exclude-standard', repo));
if st ~= 0, error("slc:checkPublic", "git の一覧を読めません (%s): %s", repo, out); end
files = splitlines(strtrim(string(out)));
files = files(strlength(files) > 0);
files = files(isfile(fullfile(repo, files)));            % 消したもの (まだコミットしていない) は除く

forbidName = ["CLAUDE.md", "CLAUDE.local.md", "presenter_muramatsu", ".s2vtrain"];
forbidText = ["drive.mathworks.com/" + "sharing", ...  % MATLAB Drive の共有リンク (2 つに分けて、このファイル自身に当たらないように)
    "msip" + "slidetools", "s2v" + "-review", "s2v" + "-messages", "animatedslide" + "-mailbox"];   % 研究室の共有フォルダ・伝言の箱 (SlideLab に)
noteText = ["先生の", "伝言"];

bad = strings(0, 1); notes = strings(0, 1);
for f = files(:)'
    [~, nm, ext] = fileparts(f);
    if any(contains(f, forbidName)) || any(nm + ext == forbidName)
        bad(end+1, 1) = f + " (公開しないファイル)"; %#ok<AGROW>
        continue
    end
    if lower(ext) == ".aslpres"
        bad = [bad; zipHits(fullfile(repo, f), f, forbidName, forbidText)]; %#ok<AGROW>
        continue
    end
    if ~isText(ext), continue; end
    t = slc.readText(fullfile(repo, f));
    hit = forbidText(arrayfun(@(x) contains(t, x), forbidText));   % contains(t, 配列) は「どれか」を 1 つの値で返すので語ごとに
    if ~isempty(hit), bad(end+1, 1) = f + " (" + strjoin(hit, "・") + ")"; end %#ok<AGROW>
    hit = noteText(arrayfun(@(x) contains(t, x), noteText));
    if f ~= "tools/checkPublic.m" && ~isempty(hit)
        notes(end+1, 1) = f + " (" + strjoin(hit, "・") + ")"; %#ok<AGROW>
    end
end
if nargout == 0 || opts.Error
    fprintf("%s: %d ファイルを調べました\n", repo, numel(files));
    if ~isempty(notes), fprintf("  知らせ (%d): 経緯の言葉が残っています\n", numel(notes)); fprintf("    %s\n", notes); end
end
if ~isempty(bad) && opts.Error
    error("slc:checkPublic", "公開してはいけないものがあります:\n  %s", strjoin(bad, newline + "  "));
end
if isempty(bad) && (nargout == 0 || opts.Error), fprintf("  公開してはいけないものはありません\n"); end
end

function tf = isText(ext)
tf = ismember(lower(ext), [".m", ".md", ".tex", ".sty", ".json", ".js", ".html", ".css", ".csv", ".txt", ".py", ".ps1", ...
    ".webmanifest", ".yml", ".yaml", ".bib", ".xml", ".sh", ".cfg", ".latexmkrc", ""]);
end

function hits = zipHits(zf, rel, forbidName, forbidText)
hits = strings(0, 1);
tmp = string(tempname); mkdir(tmp); c = onCleanup(@() rmdir(tmp, "s"));
inner = string(unzip(zf, tmp));
inner = inner(:);
for g = inner'
    r = erase(g, tmp + filesep);
    if any(contains(r, forbidName)), hits(end+1, 1) = rel + " の中の " + r + " (公開しないファイル)"; continue; end %#ok<AGROW>
    [~, ~, ext] = fileparts(g);
    if isText(ext) && isfile(g) && any(contains(slc.readText(g), forbidText))
        hits(end+1, 1) = rel + " の中の " + r + " (限定情報)"; %#ok<AGROW>
    end
end
end
