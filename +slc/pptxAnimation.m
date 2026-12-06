function A = pptxAnimation(slideXml)
% PPTXANIMATION  スライドの XML から、クリックの段階ごとの図形の表示を求める
%
%   A = slc.pptxAnimation(fileread("ppt/slides/slide3.xml"))
%
%   A.K    : クリックの回数 (段階は 0..K。0 はクリック前)
%   A.spid : アニメーションの対象の図形 ID (cNvPr の id。PowerPoint の Shape.Id と同じ)
%   A.vis  : numel(spid) × (K+1) の logical。段階ごとに表示するか
%
%   メインのシーケンス (mainSeq) だけを見る (図形をクリックして動くトリガーは無視する)。
%   最初の効果が「開始」(presetClass="entr") の図形は、その段階までは表示しない。
%   「終了」(exit) の図形は、その段階から表示しない。「強調」(emph)・「軌跡」(path) は表示を変えない。
%   段落ごとの登場は、図形ごとの登場として扱う (最初の段落が出る段階で図形全体を表示する)。

xml = string(slideXml);
A = struct(K=0, spid=zeros(0, 1), vis=false(0, 1));
i0 = strfind(xml, 'nodeType="mainSeq"');
if isempty(i0), return; end
body = extractAfter(xml, i0(1));
i1 = strfind(body, 'nodeType="interactiveSeq"');
if ~isempty(i1), body = extractBefore(body, i1(1)); end

% 効果ごとに (presetClass, nodeType, 対象の spid) を文書の順に取り出す
tok = regexp(char(body), '<p:cTn\s[^>]*presetClass="(\w+)"[^>]*nodeType="(\w+)"[^>]*>.*?<p:spTgt spid="(\d+)"', "tokens");
if isempty(tok), return; end
cls = string(cellfun(@(t) t{1}, tok, UniformOutput=false));
node = string(cellfun(@(t) t{2}, tok, UniformOutput=false));
spid = str2double(string(cellfun(@(t) t{3}, tok, UniformOutput=false)));

K = sum(node == "clickEffect");
ids = unique(spid, "stable")';
vis = true(numel(ids), K + 1);
seen = false(numel(ids), 1);
step = 0;
for j = 1:numel(cls)
    if node(j) == "clickEffect", step = step + 1; end
    r = find(ids == spid(j));
    if cls(j) == "exit"
        vis(r, step + 1:end) = false;
    elseif cls(j) == "entr" && ~seen(r)
        vis(r, 1:step) = false;
    end
    seen(r) = true;
end
A = struct(K=K, spid=ids, vis=vis);
end
