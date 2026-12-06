function [names, files] = soundNames(dir)
% SOUNDNAMES  使える効果音の名前 (内蔵の音 + 効果音のフォルダの音)
%
%   [names, files] = slc.soundNames("my_sounds")
%   names : 内蔵の "chime" "click" "pop" に続けて、フォルダの音声ファイル (WAV・MP3・M4A・AIFF・FLAC・OGG) の名前
%           (拡張子を除いた名前。セリフに [!名前] と書く。英数字・_・- だけの名前に限る)
%   files : 名前 → ファイルのパス (containers.Map。フォルダの音だけ)
%   内蔵の音と同じ名前のファイルは使わない (内蔵の音が先)。

arguments
    dir (1, 1) string = ""
end
names = ["chime", "click", "pop"];
files = containers.Map("KeyType", "char", "ValueType", "any");
if strlength(dir) == 0 || ~isfolder(dir), return; end
d = struct2table(builtin("dir", char(dir)), AsArray=true);
d = d(~d.isdir, :);
for i = 1:height(d)
    [~, n, e] = fileparts(string(d.name{i}));
    if ~ismember(lower(e), [".wav", ".mp3", ".m4a", ".aif", ".aiff", ".flac", ".ogg"]), continue; end
    if isempty(regexp(n, '^[\w-]+$', "once")) || ismember(n, names), continue; end
    names(end + 1) = n; %#ok<AGROW>
    files(char(n)) = string(fullfile(dir, d.name{i}));
end
end
