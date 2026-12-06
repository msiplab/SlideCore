function S = readScript(src, nSlides)
% READSCRIPT  セリフを読み込み、スライドごとに 1 行の table にする
%
%   S = slc.readScript("script.md", nSlides)    % Markdown 形式 (推奨)
%   S = slc.readScript("script.csv", nSlides)   % CSV 形式
%   S = slc.readScript("scripts", nSlides)      % フォルダ内の 01.txt, 02.txt, ... (英語は 01_en.txt)
%
%   ■ Markdown 形式 (.md / .txt, UTF-8)
%       # slide 1
%       @rate 1.1
%       本日は画像復元について説明します。
%       @en
%       Today we discuss image restoration.
%
%       # slide 2
%       まず[*ウェーブレット変換]を復習します。
%     - 「# slide 番号」(または「# 番号」「## スライド 番号」) でスライドを区切る。番号の後ろは自由
%     - 「@rate / @padBefore / @padAfter 値」でスライドごとの設定 (省略時は全体設定)
%     - 「@en」の行から下は英語、「@ja」で日本語に戻る (各スライドの始めは日本語)
%     - 改行はつないで 1 つのセリフにする (日本語どうしは詰め、英数字の間は空白)
%     - <!-- ... --> はコメント
%
%   ■ CSV 形式 (UTF-8, 1 行目ヘッダー)
%     slide, text … 必須。同じスライド番号の行は連結。text は日本語
%     text_en, rate, padBefore, padAfter … 任意。text_en は英語
%     セリフにカンマを含む場合は "..." で囲む。
%
%   どちらもセリフ中にポインタ指定 [*語] などを書ける (slc.parseMarkers)。
%   S は slc.emptyScript と同じ変数 (slide, text, textEn, rate, padBefore, padAfter) を持つ table。
%   nSlides を省略すると、セリフ中の最大スライド番号を使う。

arguments
    src     string
    nSlides double = NaN
end

[~, ~, ext] = fileparts(src);
if isfolder(src)
    S = readFolder(src, nSlides);
elseif lower(ext) == ".csv"
    S = readCsv(src, nSlides);
else
    S = readMarkdown(src, nSlides);
end
S.text   = strtrim(regexprep(S.text, '\s+', ' '));   % 改行や連続空白を 1 つの空白に
S.textEn = strtrim(regexprep(S.textEn, '\s+', ' '));
end

function S = readFolder(src, nSlides)
if isnan(nSlides)
    d = dir(fullfile(src, "*.txt"));
    nSlides = max([0, str2double(extractBefore(string({d.name}), 3))], [], "omitnan");
end
S = slc.emptyScript(nSlides);
for k = 1:nSlides
    f = fullfile(src, sprintf("%02d.txt", k));
    if isfile(f), S.text(k) = joinLines(splitlines(slc.readText(f))); end
    f = fullfile(src, sprintf("%02d_en.txt", k));
    if isfile(f), S.textEn(k) = joinLines(splitlines(slc.readText(f))); end
end
end

function S = readCsv(src, nSlides)
T = slc.readCsv(src);                                  % readtable は絵文字 (4 バイトの文字) を壊すので自前で読む (0.3.1)
if ~all(ismember(["slide", "text"], string(T.Properties.VariableNames)))
    error(slc.tr("CSV には slide と text の列が必要です: %s"), src);
end
numVars = intersect(["slide", "rate", "padBefore", "padAfter"], string(T.Properties.VariableNames));
txtVars = intersect(["text", "text_en"], string(T.Properties.VariableNames));
for v = numVars
    T.(v) = str2double(T.(v));
end

if isnan(nSlides), nSlides = max([0; T.slide], [], "omitnan"); end
S = slc.emptyScript(nSlides);
for r = 1:height(T)
    s = T.slide(r);
    if isnan(s) || s < 1 || s > nSlides || s ~= round(s), continue; end
    for v = ["text", "text_en"; "text", "textEn"]
        if ~ismember(v(1), txtVars), continue; end
        t = T.(v(1))(r);
        if ismissing(t) || strlength(t) == 0, continue; end
        if strlength(S.(v(2))(s)) > 0, S.(v(2))(s) = S.(v(2))(s) + " "; end
        S.(v(2))(s) = S.(v(2))(s) + t;
    end
    for v = ["rate", "padBefore", "padAfter"]   % 最初に指定された値を採用
        if ismember(v, numVars) && isnan(S.(v)(s)), S.(v)(s) = T.(v)(r); end
    end
end
end

function S = readMarkdown(src, nSlides)
txt = slc.readText(src);
txt = regexprep(txt, '<!--.*?-->', '');            % コメント
lines = splitlines(txt);
slide = []; body = {}; bodyEn = {}; params = {};
cur = 0; lang = "ja";
for i = 1:numel(lines)
    ln = strtrim(lines(i));
    hdr = regexp(ln, "^#+\s*(?:slide|スライド)?\s*(\d+)", 'tokens', 'once', 'ignorecase');
    if ~isempty(hdr)
        cur = numel(slide) + 1;
        slide(cur) = str2double(hdr(1)); %#ok<AGROW>
        body{cur} = strings(0, 1); %#ok<AGROW>
        bodyEn{cur} = strings(0, 1); %#ok<AGROW>
        params{cur} = struct(); %#ok<AGROW>
        lang = "ja";
        continue
    end
    if cur == 0, continue; end                     % 最初の見出しより前は無視
    if any(lower(ln) == ["@en", "@ja"]), lang = extractAfter(lower(ln), 1); continue; end
    p = regexp(ln, '^@(rate|padBefore|padAfter)\s+([-+0-9.eE]+)\s*$', 'tokens', 'once');
    if ~isempty(p)
        params{cur}.(p(1)) = str2double(p(2)); %#ok<AGROW>
    elseif lang == "en"
        bodyEn{cur}(end+1) = ln; %#ok<AGROW>
    else
        body{cur}(end+1) = ln; %#ok<AGROW>
    end
end
if isnan(nSlides), nSlides = max([0, slide]); end
S = slc.emptyScript(nSlides);
for j = 1:numel(slide)
    s = slide(j);
    if s < 1 || s > nSlides, continue; end
    S.text(s) = appendText(S.text(s), joinLines(body{j}));
    S.textEn(s) = appendText(S.textEn(s), joinLines(bodyEn{j}));
    for v = string(fieldnames(params{j}))'
        S.(v)(s) = params{j}.(v);
    end
end
end

function a = appendText(a, b)
if strlength(a) > 0 && strlength(b) > 0, a = a + " "; end
a = a + b;
end

function t = joinLines(lines)
% 行をつなぐ。日本語どうしは詰め、英数字が隣り合うときだけ空白を入れる
t = "";
for ln = strtrim(lines(:))'
    if ln == "", continue; end
    if strlength(t) > 0
        a = char(extractAfter(t, strlength(t) - 1));
        b = char(extractBefore(ln, 2));
        if a < 128 || b < 128, t = t + " "; end
    end
    t = t + ln;
end
end
