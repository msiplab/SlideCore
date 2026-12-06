function [root, python, script] = findSbv2(cfg)
% FINDSBV2  Style-Bert-VITS2 (日本語向けの音声合成。JP-Extra) の場所と、その Python と、呼び出すスクリプトを探す
%
%   [root, python, script] = slc.findSbv2(cfg)
%
%   root   : cfg.sbv2Root。空なら ~/.local/src/Style-Bert-VITS2、%USERPROFILE%\Style-Bert-VITS2、C:\Style-Bert-VITS2 の順
%   python : root の .venv (Linux・macOS: .venv/bin/python、Windows: .venv\Scripts\python.exe) か、
%            Windows の配布版の venv\Scripts\python.exe
%   script : このアプリの tools/sbv2_tts.py
%   見つからないものは ""。

root = ""; python = "";
script = string(fullfile(slc.coreRoot(), "tools", "sbv2_tts.py"));
cand = strings(1, 0);
if isfield(cfg, "sbv2Root") && strlength(cfg.sbv2Root) > 0, cand = string(cfg.sbv2Root); end
cand = [cand, fullfile(string(getenv("HOME")), ".local", "src", "Style-Bert-VITS2"), ...
    fullfile(string(getenv("USERPROFILE")), "Style-Bert-VITS2"), "C:\Style-Bert-VITS2"];
for r = cand(strlength(cand) > 0)
    if ~isfile(fullfile(r, "style_bert_vits2", "tts_model.py")), continue; end
    for p = [fullfile(r, ".venv", "bin", "python"), fullfile(r, ".venv", "Scripts", "python.exe"), ...
            fullfile(r, "venv", "Scripts", "python.exe"), fullfile(r, "venv", "bin", "python")]
        if isfile(p), root = string(r); python = string(p); return; end
    end
end
end
