function D = readDict(file)
% READDICT  読み替え辞書 (CSV: from,to[,lang]) を読み込む
%
%   D = slc.readDict("dict.csv")
%   D は string 変数 from, to, lang を持つ table。file が空なら空の table を返す。
%   lang は "ja" / "en" (その言語の音声にだけ使う)。列がない・空欄なら "ja"。

D = table(strings(0, 1), strings(0, 1), strings(0, 1), VariableNames=["from", "to", "lang"]);
if strlength(file) == 0 || ~isfile(file), return; end
T = slc.readCsv(file);                                 % readtable は絵文字 (4 バイトの文字) を壊すので自前で読む (0.3.1)
vars = intersect(["from", "to", "lang"], string(T.Properties.VariableNames), "stable");
if ~all(ismember(["from", "to"], vars)), error(slc.tr("辞書の CSV には from と to の列が必要です: %s"), file); end
n = height(T);
D = table(T.from, T.to, repmat("ja", n, 1), VariableNames=["from", "to", "lang"]);
if ismember("lang", vars), D.lang = lower(strtrim(T.lang)); end
D = fillmissing(D, "constant", "");
D.lang(D.lang == "") = "ja";
D(D.from == "", :) = [];
end
