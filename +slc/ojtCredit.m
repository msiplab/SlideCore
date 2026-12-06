function s = ojtCredit(cfg, lang)
% OJTCREDIT  pyopenjtalk の声の表示 (CC BY 3.0 の表示義務。動画の印・発表画面・CREDITS)
%
%   s = slc.ojtCredit(cfg)          % "Open JTalk (pyopenjtalk) / HTS Voice「Mei」© 名古屋工業大学 MMDAgent Project Team (CC BY 3.0)"
%   s = slc.ojtCredit(cfg, "en")

arguments
    cfg struct = struct()
    lang string = "ja"
end
v = "mei"; if isfield(cfg, "ojtVoice") && strlength(cfg.ojtVoice) > 0, v = lower(string(cfg.ojtVoice)); end
if v == "m001"
    if lang == "en", s = "Open JTalk (pyopenjtalk) / HTS Voice ""NIT ATR503 M001"" © Nagoya Institute of Technology (CC BY 3.0)";
    else, s = "Open JTalk (pyopenjtalk) / HTS Voice「NIT ATR503 M001」© 名古屋工業大学 (CC BY 3.0)"; end
else
    if lang == "en", s = "Open JTalk (pyopenjtalk) / HTS Voice ""Mei"" © Nagoya Institute of Technology, MMDAgent Project Team (CC BY 3.0)";
    else, s = "Open JTalk (pyopenjtalk) / HTS Voice「Mei」© 名古屋工業大学 MMDAgent Project Team (CC BY 3.0)"; end
end
end
