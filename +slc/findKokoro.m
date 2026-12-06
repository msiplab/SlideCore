function [root, python, script, models] = findKokoro(cfg)
% FINDKOKORO  Kokoro (英語の音声合成。kokoro-onnx) の場所と、その Python と、呼び出すスクリプトを探す
%
%   [root, python, script, models] = slc.findKokoro(cfg)
%
%   root   : cfg.kokoroRoot。空なら ~/.local/share/slc/kokoro (Windows: %LOCALAPPDATA%\slc\kokoro)
%            中に python/ (kokoro-onnx と soundfile を入れた venv) と models/ (kokoro-v1.0.onnx・voices-v1.0.bin)
%   python : root/python/bin/python (Windows: root\python\Scripts\python.exe)
%   script : SlideCore の tools/kokoro_tts.py
%   見つからないものは ""。入れ方はユーザーマニュアルの「声 (音声合成)」。

root = ""; python = ""; models = "";
script = string(fullfile(slc.coreRoot(), "tools", "kokoro_tts.py"));
cand = strings(1, 0);
if isfield(cfg, "kokoroRoot") && strlength(cfg.kokoroRoot) > 0, cand = string(cfg.kokoroRoot); end
if ispc
    cand(end+1) = fullfile(string(getenv("LOCALAPPDATA")), "slc", "kokoro");
else
    cand(end+1) = fullfile(string(getenv("HOME")), ".local", "share", "slc", "kokoro");
end
for r = cand(strlength(cand) > 0)
    m = fullfile(r, "models");
    if ~isfile(fullfile(m, "kokoro-v1.0.onnx")) || ~isfile(fullfile(m, "voices-v1.0.bin")), continue; end
    for p = [fullfile(r, "python", "bin", "python"), fullfile(r, "python", "Scripts", "python.exe")]
        if isfile(p), root = string(r); python = string(p); models = string(m); return; end
    end
end
end
