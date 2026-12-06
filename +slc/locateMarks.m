function [ev, msgs] = locateMarks(ctx, k, marks, cfg)
% LOCATEMARKS  セリフの印 ([*語]・[*x,y]・[*@名前]・[*-]) が、スライド k のどこを指すかを求める (時刻は扱わない)
%
%   [ev, msgs] = slc.locateMarks(ctx, k, marks, cfg)
%
%   ctx   : slc.pointerContext の結果
%   marks : slc.parseMarkers の 2 番目の返り値 (t は呼ぶ側が決める。動画では秒、ライブ発表では印の順番など)
%   ev    : slc.resolvePointers の clips(k).pointer と同じ構造体配列 (t, x, y: ページ比率, hold, label, kind, box)。
%           t の順に並べる。見つからない印は入れず、msgs に理由を書く。
%   VoicedSlide (動画) は slc.resolvePointers の中から、AnimatedSlide (ライブ発表。音声の時刻が無い) は直接呼ぶ。

ev = repmat(struct(t=0, x=NaN, y=NaN, hold=0, label="", kind="", box=nan(1, 4)), 0, 1);
msgs = strings(0, 1);
for m = marks(:)'
    e = struct(t=m.t, x=m.x, y=m.y, hold=cfg.pointerHold, label="", kind=m.kind, box=nan(1, 4));
    switch m.kind
        case "hide"
            e.label = "-";
        case "xy"
            e.label = sprintf("%.2f,%.2f", e.x, e.y);
        case "anchor"                         % tex の \pointhere{名前} の位置
            pt = slc.anchorPoint(ctx, k, m.word);
            if isnan(pt(1))
                msgs(end+1) = sprintf(slc.tr("スライド %d: \\pointhere{%s} がありません"), k, m.word); %#ok<AGROW>
                continue
            end
            e.x = pt(1); e.y = pt(2); e.label = "@" + m.word; e.kind = "xy";
        case "word"
            [pt, ~, box] = slc.locate(ctx, k, m.word);
            if isnan(pt(1))
                msgs(end+1) = sprintf(slc.tr("スライド %d: 「%s」がスライド上に見つかりません"), k, m.word); %#ok<AGROW>
                continue
            end
            e.x = pt(1); e.y = pt(2); e.label = m.word; e.box = box;
    end
    ev(end+1, 1) = e; %#ok<AGROW>
end
for i = 1:numel(ev)                       % 座標指定などで語の矩形がないときは、点のまわりの小さな正方形
    if isnan(ev(i).box(1)) && ~isnan(ev(i).x)
        ev(i).box = [ev(i).x - 0.03, ev(i).y - 0.03, ev(i).x + 0.03, ev(i).y + 0.03];
    end
end
if ~isempty(ev)
    [~, ord] = sort([ev.t]);
    ev = ev(ord);
end
end
