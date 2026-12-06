function [plain, marks, sounds] = parseMarkers(text)
% PARSEMARKERS  セリフ中のポインタ指定 [*...] と効果音の印 [!名前] を取り出す
%
%   [plain, marks] = slc.parseMarkers("まず[*劣化モデル]を確認します。")
%   [plain, marks, sounds] = slc.parseMarkers("[!chime]では始めます。")
%
%   書式:
%     [*語]          … 「語」を読み上げ、その瞬間にスライド上の「語」を指す
%     [*読み|探す語]  … 「読み」を読み上げ、スライド上の「探す語」を指す
%     [*0.72,0.55]   … スライド上の座標 (左上 0,0 / 右下 1,1) を指す。読み上げない
%     [*@名前]       … tex の \pointhere{名前} で記録した位置を指す。読み上げない
%     [*-]           … ポインタを消す。読み上げない
%     [!名前]        … ここで効果音を鳴らす。読み上げない (0.12.0。名前は英数字・_・-。内蔵の chime / click / pop
%                      か、アプリで登録した音。使う側が名前を音にする)
%
%   plain : マーカーを取り除いた (読み上げ・字幕用の) テキスト
%   marks : 構造体配列。pos (plain 中の位置, 1 始まり), kind ("word"/"xy"/"anchor"/"hide"),
%           word (探す語。anchor では名前), x, y
%   sounds: 構造体配列。pos (plain 中の位置), name (効果音の名前)

arguments
    text string
end

[tok, s, e] = regexp(text, '\[(\*[^\]]*|![\w-]+)\]', 'tokens', 'start', 'end');
marks = repmat(struct(pos=0, kind="", word="", x=NaN, y=NaN), 0, 1);
sounds = repmat(struct(pos=0, name=""), 0, 1);
plain = "";
prev = 1;
c = char(text);
for k = 1:numel(tok)
    plain = plain + string(c(prev:s(k)-1));
    prev = e(k) + 1;
    body = string(tok{k}{1});
    if startsWith(body, "!")                     % 効果音
        sounds(end+1, 1) = struct(pos=strlength(plain) + 1, name=extractAfter(body, 1)); %#ok<AGROW>
        continue
    end
    body = strtrim(extractAfter(body, 1));
    m = struct(pos=strlength(plain) + 1, kind="word", word="", x=NaN, y=NaN);
    xy = regexp(body, '^([0-9]*\.?[0-9]+)\s*,\s*([0-9]*\.?[0-9]+)$', 'tokens', 'once');
    if body == "-"
        m.kind = "hide";
    elseif contains(body, "|")                  % [*@char|@char] のように @ で始まる語も、| があれば「読み|探す語」(位置の名前に | は入らない)
        p = strtrim(split(body, "|"));
        plain = plain + p(1);
        m.word = p(2);
    elseif startsWith(body, "@")
        m.kind = "anchor";
        m.word = strtrim(extractAfter(body, 1));
    elseif ~isempty(xy)
        m.kind = "xy";
        m.x = str2double(xy(1));
        m.y = str2double(xy(2));
    else
        plain = plain + body;
        m.word = body;
    end
    if m.kind ~= "word" || strlength(m.word) > 0
        marks(end+1, 1) = m; %#ok<AGROW>
    end
end
plain = plain + string(c(prev:end));
end
