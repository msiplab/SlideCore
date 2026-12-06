function [tf, python, why] = hasMatlabWhisper(cfg)
% HASMATLABWHISPER  MATLAB の Whisper (speechClient("whisper")) を使えるか
%
%   [tf, python, why] = slc.hasMatlabWhisper(cfg)
%
%   Deep Learning Toolbox、サポートパッケージ「Audio Toolbox Interface for SpeechBrain and Torchaudio
%   Libraries」、それが呼ぶ Python のライブラリ (torch・torchaudio・transformers) を入れた Python が
%   そろっていれば true。Python は cfg.whisperPython、空なら専用の環境
%   (Linux・macOS: ~/.local/share/s2v/python-whisper、Windows: %LOCALAPPDATA%\s2v\python-whisper)。
%   Python は MATLAB の中に読み込まずに、外から実行して調べる (pyenv を後で切り替えられるように)。

arguments
    cfg struct = struct()
end
persistent cache
python = whisperPython(cfg); why = "";
if isdeployed                                         % 単独アプリ: サポートパッケージと Python のライブラリを組み込めない
    tf = false; why = slc.tr("単独アプリでは MATLAB の Whisper は使えません (whisper.cpp を使います)"); return
end
key = python;
if ~isempty(cache) && isfield(cache, "key") && cache.key == key, tf = cache.tf; why = cache.why; return; end
tf = false;
if isempty(ver("nnet")) || exist("speechClient", "file") == 0
    why = slc.tr("Deep Learning Toolbox と Audio Toolbox が要ります");
else
    try
        a = matlab.addons.installedAddons;
        if ~any(contains(string(a.Name), "SpeechBrain", IgnoreCase=true))
            why = slc.tr("サポートパッケージ「Audio Toolbox Interface for SpeechBrain and Torchaudio Libraries」がありません");
        elseif python == "" || ~isfile(python)
            why = slc.tr("Python の環境 (torch・torchaudio・transformers) がありません");
        else
            [st, ~] = system(sprintf('"%s" -c "import torch, torchaudio, transformers, pkg_resources"', python));
            tf = st == 0;
            if ~tf, why = "Python (" + python + slc.tr(") に torch・torchaudio・transformers・setuptools がありません"); end
        end
    catch e
        why = e.message;
    end
end
cache = struct(key=key, tf=tf, why=why);
end

function p = whisperPython(cfg)
p = "";
if isfield(cfg, "whisperPython") && strlength(cfg.whisperPython) > 0, p = string(cfg.whisperPython); return; end
if ispc
    c = fullfile(string(getenv("LOCALAPPDATA")), "s2v", "python-whisper", "Scripts", "python.exe");
else
    c = fullfile(string(getenv("HOME")), ".local", "share", "s2v", "python-whisper", "bin", "python");
end
if isfile(c), p = c; end
end
