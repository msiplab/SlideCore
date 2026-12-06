function [ok, why] = hasSoundInput()
% HASSOUNDINPUT  この PC でマイクから録れそうか (マイクのテスト・吹き込み・学習用の声を始める前に確かめる)
%
%   [ok, why] = slc.hasSoundInput()
%
%   Linux: PulseAudio の入力が出力の写し (名前が .monitor で終わる。null シンクの monitor など) だけなら ok = false。
%   本物の入力があっても既定の入力が写しなら ok = false (録ってもマイクの音は入らない)。VNC は音を送らないので、
%   遠くから使っているときは手元のマイクも使えない。
%   ほか: audiodevinfo に入力の機器がなければ ok = false。調べられないときは ok = true (止めない)。
%   マイクを後からつなぐこともあるので、結果はとっておかない (pactl は速い)。

ok = true; why = "";
try
    if isunix && ~ismac
        [st, out] = system("pactl list short sources 2>/dev/null");
        if st == 0
            names = strings(0, 1);
            for L = splitlines(strtrim(string(out)))'
                t = split(L, char(9));
                if numel(t) >= 2, names(end+1, 1) = t(2); end %#ok<AGROW>
            end
            real = names(~endsWith(names, ".monitor"));
            [~, info] = system("pactl info 2>/dev/null");
            def = regexp(string(info), "Default Source:\s*(\S+)", "tokens", "once");
            if isempty(real)
                ok = false;
                why = slc.tr("この PC にはマイクがありません (入力は、音の出力の写しだけです)");
            elseif ~isempty(def) && endsWith(def{1}, ".monitor")
                ok = false;
                why = slc.tr("既定の入力が、マイクではなく音の出力の写し (") + def{1} + slc.tr(") になっています。OS のサウンドの設定でマイクを既定の入力にしてください");
            end
        end
    end
    if ok
        d = audiodevinfo;
        if isempty(d.input)
            ok = false; why = slc.tr("この PC にはマイク (入力の機器) がありません");
        end
    end
catch
end
end
