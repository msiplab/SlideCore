function text = englishKana(text)
% ENGLISHKANA  日本語の文の中の英単語を、カタカナの読みに書き換える (音声合成用のテキストにだけ使う)
%
%   t = slc.englishKana("テンプレートを clone します")   % → "テンプレートを クローン します"
%
%   日本語の音声合成 (Open JTalk・Style-Bert-VITS2 など) は、辞書にない英単語をアルファベットの羅列で読む
%   (clone → シーエルオーエヌイー)。e2k (slc.findE2k。外のツール) で読みを作る。
%   すべて大文字 (PSNR)・1 文字・英単語らしくない語 (tmux・mkdir) は綴りどおり (tools/e2k_kana.py の規則)。
%   読み替え辞書は先に当てるので (slc.ttsText)、外れた読みは辞書で直せる。e2k が無ければ何もしない。
%   読みは起動中だけ覚えておく (同じ語で何度も Python を起こさない)。

persistent memo
if isempty(memo), memo = dictionary(string.empty, string.empty); end
[python, script] = slc.findE2k();
if python == "", return; end
words = unique(string(regexp(join(text, " "), "[A-Za-z]+", "match")));
need = words(~isKey(memo, words));
if ~isempty(need)
    base = string(tempname);
    in = base + ".txt"; out = base + ".out.txt";
    c = onCleanup(@() cellfun(@(f) delete(f), cellstr([in, out(isfile(out))])));
    writelines(need, in, Encoding="UTF-8");
    [st, msg] = system(sprintf('"%s" "%s" --in "%s" --out "%s"', python, script, in, out));
    if st ~= 0 || ~isfile(out)
        warning("slc:e2k", "%s", slc.tr("英単語の読み (e2k) を作れませんでした: ") + string(strtrim(msg)));
        return
    end
    r = readlines(out, Encoding="UTF-8");
    r(end+1:numel(need)) = "";
    memo(need) = reshape(r(1:numel(need)), size(need));
end
for k = 1:numel(text)
    s = text(k);
    w = unique(string(regexp(s, "[A-Za-z]+", "match")));
    for i = 1:numel(w)
        kana = memo(w(i));
        if strlength(kana) == 0, continue; end
        s = regexprep(s, "(?<![A-Za-z])" + w(i) + "(?![A-Za-z])", kana);
    end
    text(k) = s;
end
end
