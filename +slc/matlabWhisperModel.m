function folder = matlabWhisperModel(modelSize, download)
% MATLABWHISPERMODEL  MATLAB の Whisper のモデルのファイルを探して MATLAB のパスに加える (なければダウンロード)
%
%   folder = slc.matlabWhisperModel("large")          % 見つからなければ ""
%   folder = slc.matlabWhisperModel("large", true)    % なければ MathWorks からダウンロードして解凍する
%
%   置き場所は <userpath>/s2v_models (large は whisper-large-v3、ほかは whisper-<大きさ>)。
%   大きさ: large 2.9 GB、medium・small・base・tiny は小さい。ダウンロードするのはモデルだけで、
%   こちらから音声などは送らない。

arguments
    modelSize string = "large"
    download logical = false
end
name = "whisper-" + modelSize;
if modelSize == "large", name = "whisper-large-v3"; end
root = fullfile(string(userpath), "s2v_models");
if strlength(userpath) == 0, root = fullfile(string(prefdir), "s2v_models"); end
folder = "";
d = dir(fullfile(root, "**", "*"));
d = d([d.isdir] & startsWith({d.name}, name));
if ~isempty(d)
    folder = string(fullfile(d(1).folder, d(1).name));
elseif download
    if ~isfolder(root), mkdir(root); end
    url = "https://ssd.mathworks.com/supportfiles/audio/" + name + ".zip";
    zipFile = fullfile(root, name + ".zip");
    websave(zipFile, url);
    unzip(zipFile, root);
    delete(zipFile);
    folder = matlabWhisperModel(modelSize, false);
    if folder == "", folder = root; end
end
if folder ~= "", addpath(genpath(folder)); end
end
