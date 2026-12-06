function [S, anchors, extra] = parseNarration(txt, nSlides)
% PARSENARRATION  s2vnarration.sty が書き出したセリフ (.s2v / 添付ファイル) を解釈する
%
%   [S, anchors, extra] = slc.parseNarration(fileread("slides.s2v"), nSlides)
%
%   1 行 1 項目 (タブ区切り)。# で始まる行はコメント。
%     N <TAB> ページ <TAB> 言語 <TAB> セリフ           … ja (と空) は S.text、en は S.textEn。同じページ・言語は書いた順につなぐ
%     P <TAB> ページ <TAB> 名前 <TAB> x <TAB> y        … \pointhere の位置 (ページ比率)
%   ja / en 以外の言語の行 (AnimatedSlide の "asl" = キャラクター・グラフの @ 行など) はセリフにせず、
%   extra (table: page, lang, order, text。order はページの中で書いた順、text は slc.texToPlain を通したもの) に返す。
%   0.1.0 までは ja / en 以外もすべて日本語のセリフとして読んでいた。

S = slc.emptyScript(nSlides);
extra = table(zeros(0, 1), strings(0, 1), zeros(0, 1), strings(0, 1), VariableNames=["page", "lang", "order", "text"]);
order = zeros(nSlides, 1);
anchors = table(zeros(0, 1), strings(0, 1), zeros(0, 1), zeros(0, 1), ...
    VariableNames=["page", "name", "x", "y"]);
for ln = splitlines(string(txt))'
    if ln == "" || startsWith(ln, "#"), continue; end
    f = split(ln, char(9))';
    page = str2double(f(2));
    if isnan(page) || page < 1 || page > nSlides, continue; end
    switch f(1)
        case "N"
            if numel(f) < 4, continue; end
            t = slc.texToPlain(join(f(4:end), " "));
            if ~ismember(f(3), ["ja", "en", ""])
                order(page) = order(page) + 1;
                extra(end+1, :) = {page, f(3), order(page), strtrim(t)}; %#ok<AGROW>
                continue
            end
            v = "text"; if f(3) == "en", v = "textEn"; end
            if strlength(S.(v)(page)) > 0 && strlength(t) > 0
                sep = " "; if v == "text", sep = ""; end      % 日本語は詰めてつなぐ
                t = sep + t;
            end
            S.(v)(page) = S.(v)(page) + t;
        case "P"
            if numel(f) < 5, continue; end
            anchors(end+1, :) = {page, f(3), str2double(f(4)), str2double(f(5))}; %#ok<AGROW>
    end
end
end
