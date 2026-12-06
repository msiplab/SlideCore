function T = readTranscript(file)
% READTRANSCRIPT  時刻付きの文字起こしを読む (Zoom の .vtt・字幕の .srt・Whisper の .json)
%
%   T = slc.readTranscript("GMT20261001_Recording.transcript.vtt")
%
%   T.cues  : table (start, end, text, speaker)。字幕の 1 区切り (Whisper は segment) ごと。秒
%   T.words : table (start, end, text)。語ごとの時刻 (Whisper の json だけ。ほかは空)
%
%   .vtt / .srt : 「名前: 」の話者名があれば speaker に分ける
%   .json       : openai-whisper / faster-whisper の segments (words 付き)、
%                 whisper.cpp の transcription (-oj / -ojf。tokens 付きなら語の時刻にする)

arguments
    file string
end

words = table(zeros(0, 1), zeros(0, 1), strings(0, 1), VariableNames=["start", "end", "text"]);
[~, ~, ext] = fileparts(file);
switch lower(ext)
    case {".vtt", ".srt"}
        cues = readCues(file);
    case ".json"
        [cues, words] = readWhisperJson(file);
    otherwise
        error(slc.tr("対応していない文字起こしの形式です: %s (.vtt / .srt / .json)"), file);
end
T = struct(cues=cues, words=words);
end

function C = readCues(file)
L = splitlines(slc.readText(file));
L = strtrim(erase(L, char(65279)));
st = []; en = []; tx = strings(0, 1);
i = 1;
while i <= numel(L)
    tm = regexp(L(i), '^((?:\d+:)?\d+:\d+[.,]\d+)\s*-->\s*((?:\d+:)?\d+:\d+[.,]\d+)', 'tokens', 'once');
    if isempty(tm), i = i + 1; continue; end
    j = i + 1; body = strings(0, 1);
    while j <= numel(L) && strlength(L(j)) > 0 && ~contains(L(j), "-->")
        body(end+1) = L(j); %#ok<AGROW>
        j = j + 1;
    end
    st(end+1, 1) = toSec(tm(1)); en(end+1, 1) = toSec(tm(2)); %#ok<AGROW>
    tx(end+1, 1) = regexprep(join(body, " "), '<[^>]*>', ''); %#ok<AGROW>
    i = j;
end
% 話者名 (多くの行の先頭に「名前: 」がある場合だけ)
sp = strings(size(tx));
tok = regexp(tx, '^([^:：]{1,40})[:：]\s*', 'tokens', 'once');
has = ~cellfun(@isempty, tok);
if ~isempty(tx) && mean(has) >= 0.5
    sp(has) = cellfun(@(t) string(t{1}), tok(has));
    tx(has) = strtrim(regexprep(tx(has), '^[^:：]{1,40}[:：]\s*', ''));
end
C = table(st, en, tx, sp, VariableNames=["start", "end", "text", "speaker"]);
end

function [C, W] = readWhisperJson(file)
j = jsondecode(slc.readText(file));
C = table(zeros(0, 1), zeros(0, 1), strings(0, 1), strings(0, 1), VariableNames=["start", "end", "text", "speaker"]);
W = table(zeros(0, 1), zeros(0, 1), strings(0, 1), VariableNames=["start", "end", "text"]);
if isfield(j, "segments")                        % openai-whisper / faster-whisper
    seg = asCell(j.segments);
    for s = seg'
        x = s{1};
        C(end+1, :) = {x.start, x.end, strtrim(string(x.text)), ""}; %#ok<AGROW>
        if isfield(x, "words")
            for w = asCell(x.words)'
                y = w{1};
                W(end+1, :) = {y.start, y.end, string(y.word)}; %#ok<AGROW>
            end
        end
    end
elseif isfield(j, "transcription")               % whisper.cpp
    seg = asCell(j.transcription);
    for s = seg'
        x = s{1};
        C(end+1, :) = {x.offsets.from / 1000, x.offsets.to / 1000, strtrim(string(x.text)), ""}; %#ok<AGROW>
        if isfield(x, "tokens")
            for w = asCell(x.tokens)'
                y = w{1};
                if startsWith(string(y.text), "[_"), continue; end   % [_BEG_] などの特殊な記号
                W(end+1, :) = {y.offsets.from / 1000, y.offsets.to / 1000, string(y.text)}; %#ok<AGROW>
            end
        end
    end
else
    error(slc.tr("Whisper の json の形式がわかりません (segments も transcription もありません): %s"), file);
end
end

function c = asCell(x)
if isstruct(x), c = num2cell(x(:)); else, c = x(:); end
end

function s = toSec(t)
p = str2double(split(replace(t, ",", "."), ":"));
s = sum(p(:)' .* 60 .^ (numel(p)-1:-1:0));
end
