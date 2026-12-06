function t = texToPlain(t)
% TEXTOPLAIN  セリフに残った TeX の記法を取り除く (\detokenize された文字列を想定)
%
%   slc.texToPlain("これが\alert {逆問題}です。50\% の雑音")   % → "これが逆問題です。50% の雑音"
%
%   - \% \# \& \_ \$ \{ \} は記号に戻す
%   - \命令 (\alert, \textbf など) は取り除き、引数の中の文字は残す
%   - ~ は空白、$ と { } は取り除く。日本語どうしの間の空白 (tex の改行) は詰める。
%     ただし "…" の中 (AnimatedSlide の指示の値。title="線形代数 第09回" など) は詰めない
%   ポインタ指定 [*...] には手を付けない。

t = string(t);
esc = ["\%", "\#", "\&", "\_", "\$", "\{", "\}"];
ph = "<<S2V" + string(1:numel(esc)) + ">>";               % エスケープした記号を一時的に退避
t = replace(t, esc, ph);
t = regexprep(t, '\\[a-zA-Z]+\*?\s*', '');                % \命令 (と後ろの空白)
t = regexprep(t, '\\.', '');                              % そのほかの \記号
t = erase(t, ["{", "}", "$"]);
t = replace(t, "~", " ");
t = replace(t, ph, extractAfter(esc, 1));
t = strtrim(regexprep(t, '\s+', ' '));
for i = 1:numel(t)
    [q, out] = regexp(t(i), '"[^"]*"', "match", "split");
    out = regexprep(out, '(?<=[^\x00-\x7F])\s+(?=[^\x00-\x7F])', '');   % 日本語どうしの間の空白 (tex の改行) を詰める
    t(i) = join(reshape([out; [q, ""]], 1, []), "");
end
end
