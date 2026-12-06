function th = uiTheme(mode)
% UITHEME  アプリの配色 (#008855 を基調にした薄めの色)。ライト / ダーク
%
%   th = slc.uiTheme("light")   % または "dark" (uifigure の Theme.BaseColorStyle)
%
%   th.primary     … 基調色 (見出し・主なボタンの文字)
%   th.primaryPale … 基調色の薄い塗り (主なボタン・ヘルプの帯)
%   th.okFill / th.okText … 使える (寒色の薄い塗り / 文字)
%   th.ngFill / th.ngText … 使えない (暖色の薄い塗り / 文字)
%   th.muted       … 補足の文字
%   th.fill        … 主な操作のボタン・工程バーの「今」の塗り (ライト・ダークとも濃い緑)
%   th.onPrimary   … th.fill の上の文字 (白)
%   th.line        … 区切りの線
%   th.rec / th.recFill … 録音のボタンの字 (待っている間) / 録音中の塗り (字は白)
%   th.logoBg      … ロゴの下地 (ダークだけ。ロゴの文字が暗いため。ライトでは [] = テーマに任せる)
%   背景や標準の文字の色は uifigure のテーマに任せる (ここでは決めない)。

arguments
    mode string {mustBeMember(mode, ["light", "dark"])} = "light"
end
hex = @(h) double(sscanf(char(h), '%2x', 3))' / 255;
th.primary     = hex("008855");
th.primaryPale = hex("E3F3EA");
th.okFill      = hex("E2F1F4");                   % 青緑がかった薄い寒色
th.okText      = hex("00707A");
th.ngFill      = hex("FCEADB");                   % 薄い杏色 (暖色)
th.ngText      = hex("B25520");
th.muted       = [0.40 0.40 0.40];
th.fill        = hex("008855");                   % 主な操作のボタン・工程バーの「今」の塗り (白い字が読める濃さ)
th.onPrimary   = [1 1 1];                        % th.fill の上の文字
th.line        = hex("CFE0D8");                   % 区切りの線
th.rec         = hex("D32F2F");                   % 録音のボタンの字 (赤)
th.recFill     = hex("D32F2F");                   % 録音中のボタンの塗り (赤。字は白)
th.logoBg      = [];
if mode == "dark"                                 % 暗い背景で同じ印象になるように作った色
    th.primary     = fliplightness(th.primary);
    th.primaryPale = hex("173A2A");
    th.okFill      = hex("17343A");
    th.okText      = hex("72CCD4");
    th.ngFill      = hex("40291B");
    th.ngText      = hex("F0A574");
    th.muted       = [0.68 0.68 0.68];
    th.fill        = hex("1C7A52");               % ダークでも濃い緑 (明るい緑に白い字は読みにくい)
    th.onPrimary   = [1 1 1];
    th.line        = hex("3A4A42");
    th.rec         = hex("FF6B6B");                % 暗い背景で読める赤
    th.recFill     = hex("C62828");
    th.logoBg      = hex("E3F3EA");
end
end
