function v = langVar(lang)
% LANGVAR  言語コードから、セリフ table の変数名を返す ("ja" → "text", "en" → "textEn")

switch lang
    case "ja", v = "text";
    case "en", v = "textEn";
    otherwise, error(slc.tr("未対応の言語です: %s (ja / en)"), lang);
end
end
