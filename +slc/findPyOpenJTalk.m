function [python, script, voiceFile, why] = findPyOpenJTalk(cfg)
% FINDPYOPENJTALK  日本語の音声合成 pyopenjtalk の Python と、呼び出すスクリプトと、声のファイルを探す
%
%   [python, script, voiceFile, why] = slc.findPyOpenJTalk(cfg)
%
%   python    : pyopenjtalk と soundfile を入れた Python。~/.local/share/slc/python-tts → ~/.local/share/asl/python-tts
%               (Windows: %LOCALAPPDATA%\slc\python-tts → %LOCALAPPDATA%\asl\python-tts。Windows は pyopenjtalk-plus)
%   script    : SlideCore の tools/openjtalk_tts.py
%   voiceFile : cfg.ojtVoice の声のファイル。"mei" (既定) は pyopenjtalk に同梱の Mei なので "" (指定しない)。
%               "m001" は HTS Voice「NIT ATR503 M001」(男性) を ~/.local/share/slc/htsvoice/nitech_jp_atr503_m001.htsvoice
%               (Windows: %LOCALAPPDATA%\slc\htsvoice\) から探す。.htsvoice のパスを直接書いてもよい
%   why       : 見つからないときの理由 (見つかれば "")
%   どちらの声も CC BY 3.0 (名古屋工業大学など)。公開するときは表示が要る (slc.ojtCredit)。

arguments
    cfg struct = struct()
end
python = ""; voiceFile = ""; why = "";
script = string(fullfile(slc.coreRoot(), "tools", "openjtalk_tts.py"));
if ispc
    base = string(getenv("LOCALAPPDATA")); py = ["Scripts", "python.exe"];
else
    base = fullfile(string(getenv("HOME")), ".local", "share"); py = ["bin", "python"];
end
for d = ["slc", "asl"]
    c = fullfile(base, d, "python-tts", py(1), py(2));
    if isfile(c), python = string(c); break; end
end
if python == "", why = slc.tr("pyopenjtalk の Python が見つかりません (python-tts。入れ方はユーザーマニュアル)"); return; end
v = "mei"; if isfield(cfg, "ojtVoice") && strlength(cfg.ojtVoice) > 0, v = string(cfg.ojtVoice); end
switch lower(v)
    case "mei"
        voiceFile = "";
    case "m001"
        f = fullfile(base, "slc", "htsvoice", "nitech_jp_atr503_m001.htsvoice");
        if isfile(f), voiceFile = string(f);
        else, why = sprintf(slc.tr("男性の声 M001 のファイルがありません: %s (入れ方はユーザーマニュアル)"), f); end
    otherwise
        if isfile(v), voiceFile = v; else, why = sprintf(slc.tr("声のファイルがありません: %s"), v); end
end
end
