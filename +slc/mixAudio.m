function [mix, bgm, sfx] = mixAudio(voice, fs, opts)
% MIXAUDIO  声に BGM と効果音を重ねる (BGM は話している間だけ小さくする = ダッキング)
%
%   [mix, bgm, sfx] = slc.mixAudio(voice, fs, Bgm=y, Speech=[t0 t1; ...], Effects=ev)
%
%   voice  : 声 (モノラル列ベクトル)。長さが全体の長さになる
%   mix    : voice + bgm + sfx (ピークが 0.99 を超えたら全体を下げる)
%   bgm, sfx: 重ねた BGM (ダッキングとフェードの後) と効果音だけのトラック (Premiere 用に別のファイルにする)
%
%   名前と値:
%     Bgm          BGM (モノラル列ベクトル, fs)。空なら BGM なし
%     BgmLevel     BGM の大きさ (dBFS の RMS。鳴っている所で測る。既定 -32。声は levelAudio で約 -20)
%     BgmDuck      話している間と効果音の間に BGM を下げる量 (dB。既定 10。0 で下げない)
%     BgmFade      全体の始めと終わりのフェード (秒。既定 2)
%     BgmLoop      曲が全体より短ければ、つなぎ目をクロスフェードして繰り返す (既定 true。false なら曲が終わったら無音)
%     Speech       話している区間 [開始 終了] (秒、n×2)。ダッキングに使う
%     Effects      効果音: 構造体の配列 (t = 鳴らし始める秒, y = 音)。音はピークを EffectLevel にそろえる
%     EffectLevel  効果音のピーク (dBFS。既定 -18)
%     Offset       voice の始めが全体の何秒目か (既定 0。1 枚だけの試聴で、BGM を動画と同じ所から鳴らす。0.12.0)
%     Total        全体の長さ (秒。既定 Offset + voice の長さ。BGM の終わりのフェードの位置。Inf ならフェードしない)

arguments
    voice (:, 1) double
    fs (1, 1) double {mustBePositive}
    opts.Bgm (:, 1) double = zeros(0, 1)
    opts.BgmLevel (1, 1) double = -32
    opts.BgmDuck (1, 1) double {mustBeNonnegative} = 10
    opts.BgmFade (1, 1) double {mustBeNonnegative} = 2
    opts.BgmLoop (1, 1) logical = true
    opts.Speech (:, 2) double = zeros(0, 2)
    opts.Effects = struct(t={}, y={})
    opts.EffectLevel (1, 1) double = -18
    opts.Offset (1, 1) double {mustBeNonnegative} = 0
    opts.Total (1, 1) double = NaN
end

N = numel(voice);
sfx = zeros(N, 1);
busy = opts.Speech;                              % BGM を下げる区間 (話している所 + 効果音)
peak = 10 ^ (opts.EffectLevel / 20);
for i = 1:numel(opts.Effects)
    e = opts.Effects(i);
    s = e.y(:);
    if isempty(s) || max(abs(s)) == 0, continue; end
    n0 = max(0, round(e.t * fs));
    if n0 >= N, continue; end
    m = min(numel(s), N - n0);
    sfx(n0 + 1:n0 + m) = sfx(n0 + 1:n0 + m) + peak * s(1:m) / max(abs(s));
    busy(end + 1, :) = [n0, n0 + m] / fs; %#ok<AGROW>
end

bgm = zeros(N, 1);
if ~isempty(opts.Bgm) && N > 0 && any(opts.Bgm)
    src = opts.Bgm / bgmRms(opts.Bgm, fs) * 10 ^ (opts.BgmLevel / 20);
    o = round(opts.Offset * fs);                 % 全体の中の位置 (サンプル)
    bgm = tile(src, o + N, fs, opts.BgmLoop);
    bgm = bgm(o + 1:end);
    T = opts.Total * fs; if isnan(T), T = o + N; end
    nf = min(round(opts.BgmFade * fs), floor(T / 2));
    if nf > 0                                    % 全体の始めと終わりでフェード (この区間にかかる所だけ)
        g = (o + 1:o + N)';
        bgm = bgm .* min(1, g / nf) .* min(1, max(0, (T - g + 1) / nf));
    end
    bgm = bgm .* duckGain(busy, N, fs, opts.BgmDuck);
end

mix = voice + bgm + sfx;
p = max(abs(mix));
if p > 0.99                                      % 音割れしないように全体を下げる (声の大きさの比は変えない)
    mix = mix * 0.99 / p; bgm = bgm * 0.99 / p; sfx = sfx * 0.99 / p;
end
end

function r = bgmRms(y, fs)
% 鳴っている所 (50 ms の RMS が -60 dBFS より大きい所) の RMS。静かな前奏で測り違えないように
w = max(1, round(0.05 * fs));
n = floor(numel(y) / w);
if n == 0, r = max(rms(y), eps); return; end
e = sqrt(mean(reshape(y(1:n * w), w, n) .^ 2, 1));
on = e > 1e-3;
if ~any(on), on = true(size(e)); end
r = max(sqrt(mean(e(on) .^ 2)), eps);
end

function out = tile(src, N, fs, loop)
% 曲を N サンプルにする。繰り返すときは、つなぎ目を等パワーでクロスフェードする (最大 2 秒、曲の 1/4 まで)
if numel(src) >= N || ~loop
    out = [src(1:min(end, N)); zeros(max(0, N - numel(src)), 1)];
    return
end
xf = min(round(2 * fs), floor(numel(src) / 4));
a = cos((0:xf - 1)' / max(xf, 1) * pi / 2); b = sin((0:xf - 1)' / max(xf, 1) * pi / 2);
out = src;
while numel(out) < N
    k = numel(out) - xf;
    out(k + 1:k + xf) = out(k + 1:k + xf) .* a + src(1:xf) .* b;
    out = [out; src(xf + 1:end)]; %#ok<AGROW>
end
out = out(1:N);
end

function g = duckGain(busy, N, fs, duckDb)
% 区間の間は -duckDb dB。0.15 秒前から下げ始め、0.5 秒後に戻し始め、0.3 秒かけてなめらかに変える (100 Hz で計算して補間)
if duckDb == 0 || isempty(busy), g = ones(N, 1); return; end
cr = 100;
M = ceil(N / fs * cr) + 1;
target = zeros(M, 1);
for i = 1:size(busy, 1)
    a = max(1, floor((busy(i, 1) - 0.15) * cr) + 1);
    b = min(M, ceil((busy(i, 2) + 0.5) * cr) + 1);
    target(a:b) = -duckDb;
end
db = movmean(target, round(0.3 * cr));
g = interp1((0:M - 1)' / cr, 10 .^ (db / 20), (0:N - 1)' / fs, "linear", 1);
end
