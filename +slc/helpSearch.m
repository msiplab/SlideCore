function [hit, score] = helpSearch(question, S, n)
% HELPSEARCH  質問に近いマニュアルの節を探す (slc.helpIndex の節。LLM が無くても使える全文検索)
%
%   [hit, score] = slc.helpSearch("吹き込みを AnimatedSlide で使うには", S, 4)
%   hit : 近い順の節の番号 (最大 n 個。点が 0 の節は入れない)
%   点 = 質問の文字 2-gram (英数字は語) のうち、節 (見出しは 3 倍) に出るものの idf の和 / sqrt(節の長さの比)。
%   ひらがなだけの 2-gram は数えない (「には」「ます」などで関係のない節が上がるため。slc の参考セリフの選び方と同じ考え)

arguments
    question (1,1) string
    S struct
    n (1,1) double = 4
end
hit = zeros(1, 0); score = zeros(1, 0);
if isempty(S), return; end
q = grams(question);
if isempty(q), return; end
docs = arrayfun(@(s) [grams(s.title), grams(s.title), grams(s.title), grams(s.text)], S, UniformOutput=false);
N = numel(S);
df = zeros(1, numel(q));
for j = 1:numel(q), df(j) = sum(cellfun(@(d) any(d == q(j)), docs)); end
idf = log((N + 1) ./ (df + 0.5));
len = [S.chars]; len = max(len, 200) / median(max(len, 200));
sc = zeros(1, N);
for i = 1:N
    d = docs{i};
    for j = 1:numel(q)
        c = sum(d == q(j));
        if c > 0, sc(i) = sc(i) + idf(j) * min(c, 3)^0.5; end
    end
    sc(i) = sc(i) / sqrt(len(i));
end
[s, order] = sort(sc, "descend");
keep = s > 0;
hit = order(keep); score = s(keep);
hit = hit(1:min(n, end)); score = score(1:min(n, end));
end

function g = grams(t)
% 文字 2-gram (漢字・かな・カタカナ) と英数字の語 (小文字)
t = lower(char(t));
g = strings(1, 0);
words = regexp(t, '[a-z0-9][a-z0-9_.\-]*', 'match');
g = [g, string(words(cellfun(@numel, words) >= 2))];
t2 = regexprep(t, '[^\x{3040}-\x{30FF}\x{4E00}-\x{9FFF}]', ' ');   % 漢字・かな・カタカナのほかは区切り (MATLAB の正規表現は \p{} が使えない)
for w = split(string(strtrim(t2)))'
    c = char(w);
    for k = 1:numel(c) - 1
        b = c(k:k+1);
        if all(b >= char(12353) & b <= char(12438)), continue; end    % ひらがなだけ
        g(end+1) = string(b); %#ok<AGROW>
    end
end
end
