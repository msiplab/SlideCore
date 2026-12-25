function [tts, pos] = ttsText(plain, marks, D)
% TTSTEXT  読み替え辞書を適用し、マーカー位置を読み替え後のテキスト上の位置に移す
%
%   [tts, pos] = slc.ttsText(plain, marks, D)
%
%   マーカー位置でテキストを区切ってから区間ごとに辞書を適用するので、
%   読み替えで文字数が変わってもマーカーの位置がずれない。
%   pos(i) は marks(i) に対応する tts 上の位置 (1 始まり)。
%   日本語の文 (かな・漢字を含む) では、辞書の後に、辞書に無い英単語をカタカナの読みに (slc.englishKana。e2k が
%   あるとき。0.15.0)、「1 つ」「2026 年」「値」を正しく読まれる形に (slc.readCounters)、小数を 1 桁ずつ読む形にする
%   (slc.readDecimals。0.14.2)。

cuts = unique([1; [marks.pos]'; strlength(plain) + 1]);
c = char(plain);
ja = ~isempty(regexp(c, '[\x3040-\x30FF\x4E00-\x9FFF]', "once"));
segs = strings(numel(cuts) - 1, 1);
for i = 1:numel(segs)
    segs(i) = slc.applyDict(string(c(cuts(i):cuts(i+1)-1)), D);
end
if ja && ~isempty(segs)
    segs = slc.englishKana(segs);                   % 区間をまとめて渡す (Python を 1 回だけ起こす)
    segs = slc.readCounters(segs);                  % 「1 つ」→ ひとつ、「値」→ あたい (小数を書き換える前に)
    segs = slc.readDecimals(segs);
end
newPos = cumsum([1; strlength(segs)]);
tts = join([""; segs], "");
pos = zeros(numel(marks), 1);
for i = 1:numel(marks)
    pos(i) = newPos(cuts == marks(i).pos);
end
end
