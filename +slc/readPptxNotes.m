function [S, info] = readPptxNotes(pptxFile)
% READPPTXNOTES  PowerPoint (.pptx) のノートをセリフとして読み込む
%
%   [S, info] = slc.readPptxNotes("lecture.pptx")
%
%   S    : slc.emptyScript と同じ table。行は PDF のページの順 (slc.pptxToPdf で書き出した PDF と一致する)
%   info : 構造体。nSlides (全スライド数), hidden (非表示スライドの番号), slide (S の各行の元のスライド番号),
%          anim (元のスライドごとのアニメーション。slc.pptxToPdf に渡す),
%          script (PDF のページごとに「# slide N」を付けた台本の行。AnimatedSlide が @ 行を抜き出すのに使う)
%
%   ノートは、このアプリのセリフ (.md) と同じ書き方ができる (slc.readScript)。
%     - [*語] でポインタ、@rate / @padBefore / @padAfter でスライドごとの設定
%     - @en の行から下は英語 (字幕・英語の音声用)、@ja で日本語に戻る
%     - @click だけの行で区切ると、アニメーションのクリックの段階ごとに別のページ (セリフ) になる。
%       区切りが段階より多ければ残りは最後の段階に、少なければ残りの段階はセリフなし (無音で表示)。
%       @click を書かないスライドは、アニメーションが終わった状態の 1 ページ
%     - AnimatedSlide の @ 行 (@char・@quiz など) も書ける (AnimatedSlide が info.script から抜き出す。VoicedSlide ではセリフになる)
%   非表示スライドは除く (PDF に出ないため)。
%   .pptx は ZIP にまとめた XML なので、unzip して読む (PowerPoint は不要)。

arguments
    pptxFile string
end

if ~isfile(pptxFile), error(slc.tr("pptx が見つかりません: %s"), pptxFile); end
tmp = string(tempname);
c = onCleanup(@() rmdir(tmp, "s"));
unzip(pptxFile, tmp);

% スライドの順番: presentation.xml の sldIdLst の r:id → presentation.xml.rels の Target
pres = readXml(fullfile(tmp, "ppt", "presentation.xml"));
ids = regexp(char(extractBetween(pres, "<p:sldIdLst>", "</p:sldIdLst>")), 'r:id="([^"]+)"', "tokens");
ids = string(cellfun(@(t) t{1}, ids, UniformOutput=false));
rels = relTargets(fullfile(tmp, "ppt", "_rels", "presentation.xml.rels"));

n = numel(ids);
text = strings(n, 1); hidden = false(n, 1);
anim = repmat(struct(expand=false, K=0, spid=zeros(0, 1), vis=false(0, 1)), n, 1);
for k = 1:n
    slideFile = fullfile(tmp, "ppt", rels(ids(k)));
    xml = readXml(slideFile);
    hidden(k) = contains(extractBefore(xml, "<p:cSld"), 'show="0"');
    A = slc.pptxAnimation(xml);
    anim(k).K = A.K; anim(k).spid = A.spid; anim(k).vis = A.vis;
    [d, f, e] = fileparts(slideFile);
    srel = relTargets(fullfile(d, "_rels", f + e + ".rels"));
    notes = srel.values;
    notes = notes(contains(notes, "notesSlide"));
    if isempty(notes), continue; end
    text(k) = notesBody(readXml(fullfile(d, notes(1))));
end

% PDF の 1 ページ = 1 行。@click を書いたアニメーション付きのスライドは、クリックの段階ごとに行を分ける
md = strings(0, 1); slide = zeros(1, 0); page = 0;
for k = find(~hidden)'
    parts = splitClicks(text(k));
    if numel(parts) > 1 && anim(k).K > 0
        anim(k).expand = true;
        K = anim(k).K;
        if numel(parts) > K + 1, parts = [parts(1:K); join(parts(K+1:end), newline)]; end
        parts(end+1:K+1) = "";
    else
        parts = join(parts, newline);
    end
    for s = 1:numel(parts)
        page = page + 1;
        md = [md; "# slide " + page; parts(s); ""]; %#ok<AGROW>
        slide(end+1) = k; %#ok<AGROW>
    end
end
f = tmp + "_notes.md";
c2 = onCleanup(@() deleteIfExists(f));
fid = fopen(f, "w", "n", "UTF-8");
fprintf(fid, "%s\n", md);
fclose(fid);
S = slc.readScript(f, page);
info = struct(nSlides=n, hidden=find(hidden)', slide=slide, anim=anim, script=md);
end

function parts = splitClicks(t)
% ノートを「@click」だけの行で区切る
L = splitlines(t);
cut = [0; find(matches(strtrim(L), "@click", IgnoreCase=true)); numel(L) + 1];
parts = strings(numel(cut) - 1, 1);
for i = 1:numel(cut) - 1
    parts(i) = strtrim(join(L(cut(i)+1:cut(i+1)-1), newline));
end
end

function s = readXml(f)
s = slc.readText(f);
end

function m = relTargets(f)
% Relationship の Id → Target (パスは rels のあるフォルダの親からの相対)
m = dictionary(string.empty, string.empty);
if ~isfile(f), return; end
r = regexp(char(readXml(f)), '<Relationship\s[^>]*>', "match");
for xc = r
    x = xc{1};
    id = regexp(x, 'Id="([^"]+)"', "tokens", "once");
    tg = regexp(x, 'Target="([^"]+)"', "tokens", "once");
    if ~isempty(id) && ~isempty(tg), m(id{1}) = replace(tg{1}, "/", filesep); end
end
end

function t = notesBody(xml)
% ノートのページの本文 (placeholder type="body") の段落を改行でつなぐ
t = "";
for spc = regexp(char(xml), '<p:sp>.*?</p:sp>', "match")
    sp = spc{1};
    if ~contains(sp, 'type="body"'), continue; end
    paras = regexp(sp, '<a:p>.*?</a:p>|<a:p/>', "match");
    lines = strings(numel(paras), 1);
    for i = 1:numel(paras)
        p = regexprep(paras{i}, '<a:br\s*/>', '<a:t>&#10;</a:t>');
        runs = regexp(p, '<a:t(?:\s[^>]*)?>(.*?)</a:t>', "tokens");
        lines(i) = strjoin([string.empty, string(cellfun(@(r) [r{:}], runs, UniformOutput=false))], "");
    end
    t = strtrim(join(unescape(lines), newline));
    return
end
end

function s = unescape(s)
s = replace(s, ["&lt;", "&gt;", "&quot;", "&apos;", "&#10;"], ["<", ">", """", "'", newline]);
s = replace(s, "&amp;", "&");
end

function deleteIfExists(f)
if isfile(f), delete(f); end
end
