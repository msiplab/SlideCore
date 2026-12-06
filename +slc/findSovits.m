function [root, python, script] = findSovits(cfg)
% FINDSOVITS  GPT-SoVITS (講義の声に似せる音声合成) の場所と、その Python と、呼び出すスクリプトを探す
%
%   [root, python, script] = slc.findSovits(cfg)
%
%   root   : cfg.sovitsRoot。空なら ~/.local/src/GPT-SoVITS、%USERPROFILE%\GPT-SoVITS、C:\GPT-SoVITS の順
%   python : root の .venv (Linux・macOS: .venv/bin/python、Windows: .venv\Scripts\python.exe) か、
%            Windows の配布版の runtime\python.exe
%   script : このアプリの tools/sovits_tts.py
%   見つからないものは ""。

root = ""; python = "";
script = string(fullfile(slc.coreRoot(), "tools", "sovits_tts.py"));
cand = strings(1, 0);
if isfield(cfg, "sovitsRoot") && strlength(cfg.sovitsRoot) > 0, cand = string(cfg.sovitsRoot); end
cand = [cand, fullfile(string(getenv("HOME")), ".local", "src", "GPT-SoVITS"), ...
    fullfile(string(getenv("USERPROFILE")), "GPT-SoVITS"), "C:\GPT-SoVITS"];
for r = cand(strlength(cand) > 0)
    if ~isfile(fullfile(r, "GPT_SoVITS", "TTS_infer_pack", "TTS.py")), continue; end
    for p = [fullfile(r, ".venv", "bin", "python"), fullfile(r, ".venv", "Scripts", "python.exe"), fullfile(r, "runtime", "python.exe")]
        if isfile(p), root = string(r); python = string(p); return; end
    end
end
end
