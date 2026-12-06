function V = listVoices(engine)
% LISTVOICES  音声合成エンジンで使える音声の一覧 (日本語を先頭に)
%
%   V = slc.listVoices("windows")   % .NET System.Speech の音声
%   V = slc.listVoices("winrt")     % WinRT の音声 (男性の Ichiro など)
%
%   V は table (name, gender, language)。gender は "男性" / "女性" / ""。
%   取得できない場合 (Windows 以外・ほかのエンジン) は空の table。WinRT は取得に数秒かかるので、結果を覚えておく。
%   VoicedSlide の vs.listVoices から移した (0.17.0。AnimatedSlide の設定で声の名前を選べるように)。

arguments
    engine string = "windows"
end

persistent winrtCache
name = strings(0, 1); gender = strings(0, 1); language = strings(0, 1);
try
    switch engine
        case "windows"
            NET.addAssembly("System.Speech");
            s = System.Speech.Synthesis.SpeechSynthesizer;
            c = onCleanup(@() s.Dispose());
            v = s.GetInstalledVoices();
            for k = 1:v.Count
                info = v.Item(k - 1).VoiceInfo;
                name(end+1, 1) = string(info.Name); %#ok<AGROW>
                gender(end+1, 1) = string(info.Gender.ToString()); %#ok<AGROW>
                language(end+1, 1) = string(info.Culture.Name); %#ok<AGROW>
            end
        case "winrt"
            if isempty(winrtCache)
                f = string(tempname) + ".tsv";
                ps1 = fullfile(slc.coreRoot(), "+slc", "winrtTts.ps1");
                [st, msg] = system(sprintf( ...
                    'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%s" -List -Out "%s"', ps1, f));
                if st ~= 0, error("%s", msg); end
                lines = strip(splitlines(slc.readText(f)));
                delete(f);
                lines(lines == "") = [];
                winrtCache = split(lines, char(9), 2);
            end
            if ~isempty(winrtCache)
                T = reshape(winrtCache, [], 3);
                name = T(:, 1); gender = T(:, 2); language = T(:, 3);
            end
    end
catch
end
gender = replace(gender, ["Female", "Male", "NotSet", "Neutral"], [slc.tr("女性"), slc.tr("男性"), "", ""]);
V = table(name, gender, language);
[~, ord] = sort(~startsWith(V.language, "ja"));
V = V(ord, :);
end
