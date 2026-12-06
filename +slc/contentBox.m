function cb = contentBox(pageW, pageH, W, H)
% CONTENTBOX  レターボックスした画像の中で、スライドが占める範囲 [x0 y0 w h] (ピクセル)
%
%   cb = slc.contentBox(362.8, 272.1, 1920, 1080)
%   ページ上の比率 (u, v) は、画素位置 (cb(1) + u*cb(3), cb(2) + v*cb(4)) に対応する。
%   slc.fitImage と同じ計算をする。

s = min(W / pageW, H / pageH);
w = round(pageW * s);
h = round(pageH * s);
cb = [floor((W - w) / 2), floor((H - h) / 2), w, h];
end
