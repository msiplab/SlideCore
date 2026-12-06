function text = readDecimals(text)
% READDECIMALS  日本語の文の小数を、小数点より後を 1 桁ずつ読む形に書き換える (音声合成用のテキストにだけ使う)
%
%   t = slc.readDecimals("PSNR は 40.26 dB")   % → "PSNR は 40点ニロク dB" (よんじゅってん に ろく)
%   t = slc.readDecimals("0.0044")              % → "レイテンレイレイヨンヨン"
%
%   小数点より後は数字を 1 桁ずつ読む。Style-Bert-VITS2 は「40.26」を「四十点二六」に
%   直して「ニジュウロク」と読んだ (3.14 は「サンテンジュウヨン」)。かなで書けば Open JTalk も同じに読む。
%   0 は「れい」と読む (整数の部分が 0 だけのときも。「0.0044」は「れいてんれいれいよんよん」)。
%   数字はカタカナで書く (0.18.0。「25.64dB」は「にじゅうごてんろくよんでしべる」と読ませたい)。ひらがなの
%   「ろくよん」は Style-Bert-VITS2 (Open JTalk) が 1 つの数として「ろくじゅうよん」と読み、「れいななさん」も
%   「れいななじゅうさん」になった。カタカナの「ロクヨン」なら 1 桁ずつ読む。
%   版の番号・IP アドレス (0.31.5 など点が 2 つ以上) は変えない。全角の数字と点 (４０．２６) も同じ。

kana = ["レイ", "イチ", "ニ", "サン", "ヨン", "ゴ", "ロク", "ナナ", "ハチ", "キュウ"];   % カタカナ (ひらがなだと続けて 1 つの数に読む)
d = '[0-9０-９]';
expr = ['(?<![0-9０-９.．])(' d '+)[.．](' d '+)(?![0-9０-９]|[.．][0-9０-９])'];
for k = 1:numel(text)
    s = char(text(k));
    [tok, st, en] = regexp(s, expr, "tokens", "start", "end");
    for i = numel(tok):-1:1                                  % 後ろから置き換えて、前の位置をずらさない
        frac = tok{i}{2};
        digits = mod(double(frac) - double('0'), 65248);     % 全角の数字は U+FF10 (= '0' + 65248) から
        int = tok{i}{1};
        if all(mod(double(int) - double('0'), 65248) == 0), int = 'レイテン'; else, int = [int '点']; end   % 0.5 → れいてんご
        s = [s(1:st(i)-1), int, char(join(kana(digits + 1), "")), s(en(i)+1:end)];
    end
    text(k) = string(s);
end
end
