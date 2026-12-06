function out = fitImage(img, W, H)
% FITIMAGE  アスペクト比を保って W×H に収め、余白を黒で埋める (レターボックス)
%
%   out = slc.fitImage(imread("page-1.png"), 1920, 1080)

if size(img, 3) == 1, img = repmat(img, 1, 1, 3); end
img = img(:, :, 1:3);
img = im2uint8(img);
[h, w, ~] = size(img);
s = min(W / w, H / h);
img = imresize(img, [round(h * s), round(w * s)], "bicubic");
[h, w, ~] = size(img);
out = zeros(H, W, 3, "uint8");
r0 = floor((H - h) / 2);
c0 = floor((W - w) / 2);
out(r0 + (1:h), c0 + (1:w), :) = img;
end
