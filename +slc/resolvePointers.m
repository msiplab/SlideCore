function [clips, msgs] = resolvePointers(clips, ctx, cfg)
% RESOLVEPOINTERS  ポインタのイベント (いつ・どこを指すか) を clips(k).pointer に設定する
%
%   [clips, msgs] = slc.resolvePointers(clips, ctx, cfg)
%
%   cfg.pointerMode:
%     "off"    … ポインタなし
%     "manual" … ctx.manual (ポインタ指定ファイル) の時刻と位置を使う
%     "semi" / "auto" … セリフ中の [*...] (clips(k).marks) を使う
%   印の位置は slc.locateMarks が求める。clips(k).pointer は構造体配列 (t: クリップ先頭からの秒, x, y: ページ比率 (NaN は消す),
%   hold: 表示秒数, label: 表示用の説明, kind: "word"/"xy"/"hide",
%   box: 指す語の外接矩形 [x0 y0 x1 y1] (ページ比率。座標指定では点のまわりの小さな正方形))。

msgs = strings(0, 1);
ev0 = repmat(struct(t=0, x=NaN, y=NaN, hold=0, label="", kind="", box=nan(1, 4)), 0, 1);
for k = 1:numel(clips)
    ev = ev0;
    if cfg.pointerMode == "manual"
        R = ctx.manual(ctx.manual.slide == k, :);
        len = clips(k).dur / cfg.fps;
        late = R.time >= len;
        if any(late)
            msgs(end+1) = sprintf(slc.tr("スライド %d: %d 件の時刻がスライドの長さ (%.1f 秒) を超えているため使いません"), ...
                k, sum(late), len); %#ok<AGROW>
            R(late, :) = [];
        end
        for i = 1:height(R)
            e = struct(t=R.time(i), x=R.x(i), y=R.y(i), hold=R.duration(i), label=R.keyword(i), kind="word", box=nan(1, 4));
            if isnan(e.hold), e.hold = cfg.pointerHold; end
            if isnan(e.x) && strlength(R.keyword(i)) > 0
                [pt, ~, box] = slc.locate(ctx, k, R.keyword(i));
                if isnan(pt(1))
                    msgs(end+1) = sprintf(slc.tr("スライド %d: 「%s」がスライド上に見つかりません"), k, R.keyword(i)); %#ok<AGROW>
                    continue
                end
                e.x = pt(1); e.y = pt(2); e.box = box;
            elseif isnan(e.x)
                e.label = "-"; e.kind = "hide";  % 位置もキーワードもない行は「消す」
            elseif strlength(e.label) == 0
                e.label = sprintf("%.2f,%.2f", e.x, e.y); e.kind = "xy";
            end
            ev(end+1, 1) = e; %#ok<AGROW>
        end
    elseif cfg.pointerMode ~= "off"
        [ev, m] = slc.locateMarks(ctx, k, clips(k).marks, cfg);   % 印の位置 (時刻は clips(k).marks の t)
        msgs = [msgs; m]; %#ok<AGROW>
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
    clips(k).pointer = ev;
end
end
