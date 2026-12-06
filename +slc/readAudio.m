function y = readAudio(file, fs, ffmpeg)
% READAUDIO  音声ファイルを fs のモノラル列ベクトルで読む (BGM・効果音)
%
%   y = slc.readAudio("bgm.mp3", 48000)
%   y = slc.readAudio("bgm.m4a", 48000, "ffmpeg")
%   audioread で読めればそれ (WAV・AIFF・FLAC・MP3、Windows は m4a も)。だめなら ffmpeg で WAV にして読む
%   (Linux の MATLAB は m4a を読めない)。ステレオは左右を平均する。

arguments
    file (1, 1) string
    fs (1, 1) double {mustBePositive}
    ffmpeg (1, 1) string = "ffmpeg"
end

if ~isfile(file), error("slc:audioFile", slc.tr("音声のファイルが見つかりません: %s"), file); end
try
    [y, f0] = audioread(file);
catch
    tmp = string(tempname) + ".wav";
    c = onCleanup(@() deleteIf(tmp));
    [st, msg] = system(sprintf('"%s" -y -loglevel error -i "%s" -vn -ac 1 -ar %d -c:a pcm_s16le "%s"', ffmpeg, file, fs, tmp));
    if st ~= 0 || ~isfile(tmp)
        error("slc:audioFile", slc.tr("音声のファイルを読めませんでした (audioread でも ffmpeg でも): %s\n%s"), file, msg);
    end
    [y, f0] = audioread(tmp);
end
y = mean(y, 2);
if f0 ~= fs, y = resample(y, fs, f0); end
end

function deleteIf(f)
if isfile(f), delete(f); end
end
