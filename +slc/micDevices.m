function [names, ids, keys] = micDevices(opts)
% MICDEVICES  録音に使える入力の機器 (マイク) の一覧。先頭はシステムの既定 (ID -1)
%
%   [names, ids, keys] = slc.micDevices()               % audiorecorder(fs, 16, 1, id) に渡す
%   [...] = slc.micDevices(Refresh=true)                % audiodevreset で、後からつないだ機器も読み直す
%   keys : 設定 (cfg.micName) に保存する名前。システムの既定は ""。ID は一覧の中の順番なので、機器をつないだり
%          外したりすると同じ番号が別のマイクを指す。設定には名前を保存し、使うときに名前で ID を探す
%   audiodevreset は録音・再生中の audiorecorder・audioplayer を壊すおそれがあるので、Refresh は録音・再生していないときだけ
%   「システムの既定」には、分かれば実際の機器の名前を添える (どれで録っているか分かるように)。
%   Linux は PulseAudio の既定の入力の説明。Windows・macOS は名前を取れないので、選ぶ場所を添える

arguments
    opts.Refresh (1,1) logical = false
end
names = slc.tr("システムの既定") + defaultName(); ids = -1; keys = "";
try
    if opts.Refresh, audiodevreset; end          % MATLAB は起動したときの一覧を覚えている
    d = audiodevinfo;
    for i = 1:numel(d.input)
        names(end+1) = string(d.input(i).Name); %#ok<AGROW>
        ids(end+1) = d.input(i).ID; %#ok<AGROW>
        keys(end+1) = names(end); %#ok<AGROW>
    end
catch                                            % 音声の機器を調べられない (サーバーなど)
end
end

function s = defaultName()
s = "";
try
    if ispc
        s = slc.tr(" (Windows の［設定］→［システム］→［サウンド］→ 入力 で選んだもの)");
    elseif ismac
        s = slc.tr(" (システム設定の［サウンド］→ 入力 で選んだもの)");
    else
        [st, def] = system("pactl get-default-source 2>/dev/null");
        if st ~= 0, return; end
        [~, out] = system("pactl list sources 2>/dev/null");
        blocks = split(string(out), "Source #");
        b = blocks(contains(blocks, "Name: " + strtrim(def)));
        if isempty(b), return; end
        d = regexp(b(1), "Description:\s*([^\n]+)", "tokens", "once");
        if ~isempty(d), s = " (" + strtrim(d{1}) + ")"; end
    end
catch
end
end
