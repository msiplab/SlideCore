function [parts, pos] = splitSubtitle(text, maxChars, lang)
% SPLITSUBTITLE  セリフを字幕 1 枚ずつに分割する (VoicedSlide の SRT と AnimatedSlide の発表画面の字幕で共通)
%
%   parts = slc.splitSubtitle("本日は概要を説明します。まず市場です。", 40)
%   parts = slc.splitSubtitle("Today we start. First, the market.", 80, "en")
%   [parts, pos] = slc.splitSubtitle(...)   % pos(i) = parts(i) が text の何文字目から始まるか (1 始まり)
%
%   日本語 ("ja"): 「。！？!?」で文に分け (末尾の「。」は字幕から外す)、maxChars を超える文は
%                  上限内の最後の「、」で、なければ最後の空白の前で (文の中の英単語を切らない。0.7.0)、
%                  それも無ければ maxChars 文字で切る (英数字の語の途中になるときは、その語の前まで戻す。
%                  戻ると短すぎるときは語の終わりまで延ばす = 上限より長い英単語でも切らない)。
%   英語 ("en")  : 「. ! ?」とその後の空白で文に分け、maxChars を超える文は
%                  上限内の最後の「, ; :」の後で、なければ最後の空白で切る (単語は分けない)。
%   どの字幕も text の続いた一部分 (前後の空白と末尾の「。」を除く) なので、pos で元の文の位置に戻せる
%   (読み上げの時刻を slc.markTime で求めるときに使う)。
%   AnimatedSlide の web/asl-narr.js の splitSub は同じ規則の JavaScript 版 (直すときは両方を直す)。

arguments
    text     string
    maxChars double = 40
    lang     string = "ja"
end

parts = strings(0, 1);
pos = zeros(0, 1);
cursor = 1;                                          % text の中で、次の字幕を探し始める位置
if lang == "en"
    sentences = strtrim(split(strtrim(text), regexpPattern('(?<=[.!?])\s+')));
    for sentence = sentences(sentences ~= "")'
        s = sentence;
        while strlength(s) > maxChars
            head = char(extractBefore(s, maxChars + 1));
            cut = find(ismember(head, ',;:') & [head(2:end) == ' ', true], 1, "last");
            if isempty(cut) || cut < maxChars / 3
                if extractBetween(s, maxChars + 1, maxChars + 1) == " "
                    cut = maxChars;                              % ちょうど単語の切れ目
                else
                    cut = find(head == ' ', 1, "last") - 1;
                end
            end
            if isempty(cut) || cut < 1, cut = maxChars; end
            add(strtrim(extractBefore(s, cut + 1)));
            s = strtrim(extractAfter(s, cut));
        end
        if strlength(s) > 0, add(s); end
    end
    return
end

sentences = regexp(text, '[^。！？!?]+[。！？!?]*', 'match');
for sentence = string(sentences)
    s = strtrim(regexprep(strtrim(sentence), '。+$', ''));
    while strlength(s) > maxChars
        head = extractBefore(s, maxChars + 1);
        cut = find(char(head) == '、', 1, "last");
        if isempty(cut) || cut < 2, cut = softCut(char(s), maxChars); end
        add(strtrim(extractBefore(s, cut + 1)));
        s = strtrim(extractAfter(s, cut));
    end
    if strlength(s) > 0, add(s); end
end

    function add(p)
        parts(end+1, 1) = p;
        i = strfind(extractAfter(text, cursor - 1), p);
        if isempty(i), at = cursor; else, at = cursor + i(1) - 1; end
        pos(end+1, 1) = at;
        cursor = at + strlength(p);
    end
end

function cut = softCut(c, maxChars)
% 「、」で切れないとき: 上限内の最後の空白の前 (上限の 1/3 より後にあれば)。無ければ上限の文字数。
% そこが英数字の語の途中なら語の前まで戻し、戻ると短すぎる (上限の 1/3 未満) なら語の終わりまで延ばす
sp = find(c(1:maxChars) == ' ', 1, "last");
if ~isempty(sp) && sp - 1 >= maxChars / 3, cut = sp - 1; return; end
cut = maxChars;
isw = @(ch) ch < 128 & isstrprop(ch, "alphanum");
if numel(c) > cut && isw(c(cut)) && isw(c(cut + 1))
    b = cut;
    while b > 0 && isw(c(b)), b = b - 1; end
    if b >= maxChars / 3
        cut = b;
    else
        while cut < numel(c) && isw(c(cut + 1)), cut = cut + 1; end
    end
end
end
