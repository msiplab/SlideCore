function [exe, model, vad] = findWhisper(cfg)
% FINDWHISPER  whisper.cpp の whisper-cli とモデル (ggml の .bin) を探す
%
%   [exe, model, vad] = slc.findWhisper(cfg)
%
%   exe   : cfg.whisperCpp が使えればそれ。なければ PATH・よくある置き場所 (~/.local/src/whisper.cpp、
%           C:\whisper.cpp など) の build/bin/(Release/)whisper-cli。見つからなければ ""
%   model : cfg.whisperModel がファイルならそれ。なければ exe の近くと同じ置き場所の models/ggml-*.bin
%           (large-v3-turbo → large-v3 → medium → small の順)。見つからなければ ""
%   vad   : 話している区間を見つけるモデル (cfg.whisperVad か、同じ models の ggml-silero-v6.2.0 → v5.1.2)。
%           なければ "" (models/download-vad-model.sh silero-v6.2.0 で入る)。cfg.whisperVad = "none" なら使わない。
%           注意: VAD を使うと whisper.cpp の時刻は無音を除いた「詰めた時間」になる (先頭の無音 1 秒と文の間の 1 秒が消えた)。
%           時刻を元の音声に合わせたいときは "none" (slc.takeWords)

exe = ""; model = ""; vad = "";
name = "whisper-cli"; if ispc, name = "whisper-cli.exe"; end
cand = string(cfg.whisperCpp);
roots = [fullfile(string(getenv("HOME")), ".local", "src", "whisper.cpp"), ...
    fullfile(string(getenv("USERPROFILE")), "whisper.cpp"), "C:\whisper.cpp"];
for r = roots(strlength(roots) > 0)
    cand = [cand, fullfile(r, "build", "bin", name), fullfile(r, "build", "bin", "Release", name)]; %#ok<AGROW>
end
for c = cand
    if isfile(c) || (c == cfg.whisperCpp && onPath(c))
        exe = c; break
    end
end
dirs = fullfile(roots, "models");
if exe ~= "" && isfile(exe)
    dirs = [fullfile(fileparts(fileparts(fileparts(exe))), "models"), fullfile(fileparts(fileparts(fileparts(fileparts(exe)))), "models"), dirs];
end
if isfield(cfg, "whisperModel") && isfile(cfg.whisperModel)
    model = string(cfg.whisperModel);
    dirs = [string(fileparts(model)), dirs];
else
    model = first(dirs, "ggml-" + ["large-v3-turbo", "large-v3", "medium", "small"] + ".bin");
end
if isfield(cfg, "whisperVad") && string(cfg.whisperVad) == "none", vad = "";      % VAD を使わない (短い吹き込みなど。時刻が詰まらない)
elseif isfield(cfg, "whisperVad") && isfile(cfg.whisperVad), vad = string(cfg.whisperVad);
else, vad = first(dirs, "ggml-silero-" + ["v6.2.0", "v5.1.2"] + ".bin");
end
end

function f = first(dirs, names)
% names の順に、dirs のどこかにある最初のファイル (なければ "")
for n = names
    for d = dirs
        f = fullfile(d, n);
        if isfile(f), return; end
    end
end
f = "";
end

function ok = onPath(name)
if ispc, [st, ~] = system("where " + name); else, [st, ~] = system("command -v " + name); end
ok = st == 0;
end
