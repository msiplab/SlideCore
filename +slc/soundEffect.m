function y = soundEffect(name, fs, opts)
% SOUNDEFFECT  効果音 (ピーク 1 のモノラル列ベクトル)
%
%   y = slc.soundEffect("chime", 48000)
%   y = slc.soundEffect("door", 48000, Dir="my_sounds")     % 登録した音 (my_sounds/door.wav など)
%   name: 内蔵の音 "chime" (2 音のチャイム。スライドの切り替え) / "click" (短いクリック。指し棒) / "pop" (ポンと出る音)。
%   内蔵の音はその場で合成するので、ライセンスを気にせず配れる。音量は使う側 (slc.mixAudio の EffectLevel) で決める。
%   内蔵の音でなければ、Dir の中の「名前.拡張子」(slc.soundNames) か、音声ファイルのパスとして読む (slc.readAudio)。
%   どれでもなければエラー slc:soundName。

arguments
    name (1, 1) string
    fs (1, 1) double {mustBePositive}
    opts.Dir (1, 1) string = ""
    opts.Ffmpeg (1, 1) string = "ffmpeg"
end

switch name
    case "chime"                                 % E6 → C6。倍音を少し足し、指数で減衰させる
        y = zeros(round(0.9 * fs), 1);
        notes = [1318.5 0; 1046.5 0.18];
        for i = 1:size(notes, 1)
            n0 = round(notes(i, 2) * fs);
            t = (0:numel(y) - n0 - 1)' / fs;
            tone = sin(2 * pi * notes(i, 1) * t) + 0.25 * sin(2 * pi * 2 * notes(i, 1) * t) + 0.08 * sin(2 * pi * 3 * notes(i, 1) * t);
            y(n0 + 1:end) = y(n0 + 1:end) + tone .* exp(-t / 0.25) .* min(1, t / 0.005);
        end
    case "click"                                 % 2〜6 kHz の雑音を 4 ms で減衰 (乱数は固定して毎回同じ音に)
        n = round(0.03 * fs);
        t = (0:n - 1)' / fs;
        rs = RandStream("mt19937ar", Seed=1);
        [b, a] = butter(2, [2000 min(6000, 0.45 * fs)] / (fs / 2), "bandpass");
        y = filter(b, a, randn(rs, n, 1)) .* exp(-t / 0.004) + 0.3 * sin(2 * pi * 2000 * t) .* exp(-t / 0.006);
    case "pop"                                   % 900 → 400 Hz に下がる短い音
        n = round(0.12 * fs);
        t = (0:n - 1)' / fs;
        f = 400 + 500 * exp(-t / 0.02);
        y = sin(2 * pi * cumsum(f) / fs) .* exp(-t / 0.025) .* min(1, t / 0.002);
    otherwise
        [~, files] = slc.soundNames(opts.Dir);
        if isKey(files, char(name)), f = files(char(name)); elseif isfile(name), f = name; else
            error("slc:soundName", slc.tr("効果音が見つかりません: %s (内蔵の chime・click・pop か、効果音のフォルダの音の名前)"), name);
        end
        y = slc.readAudio(f, fs, opts.Ffmpeg);
        if isempty(y) || ~any(y), error("slc:soundName", slc.tr("効果音が無音です: %s"), f); end
        y = y(:);
end
m = round(0.002 * fs);                           % 終わりを 2 ms で消して、ぷつっと鳴らないように
y(end - m + 1:end) = y(end - m + 1:end) .* linspace(1, 0, m)';
y = y / max(abs(y));
end
