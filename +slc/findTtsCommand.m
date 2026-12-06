function [cmd, tool] = findTtsCommand(lang)
% FINDTTSCOMMAND  この PC に入っている音声合成のコマンドを探し、ttsEngine="command" 用のコマンドを返す
%
%   [cmd, tool] = slc.findTtsCommand("ja")
%
%   cmd  : cfg.ttsCommand に書くコマンド ({in} / {out} 入り)。見つからなければ ""
%   tool : 見つかったツールの名前 ("say" / "open_jtalk" / "espeak-ng")
%   探す順: macOS の say → Open JTalk (日本語。辞書と声も要る) → espeak-ng (英語)。Windows では探さない
%   (Windows には標準の音声があるため)。

arguments
    lang string = "ja"
end
cmd = ""; tool = "";
if ispc, return; end

if ismac && onPath("say")
    v = "Kyoko"; if lang == "en", v = "Samantha"; end
    cmd = "say -v " + v + " --data-format=LEI16@22050 -o ""{out}"" -f ""{in}""";
    tool = "say";
    return
end
if lang ~= "en" && onPath("open_jtalk")
    dic = firstExisting(["/var/lib/mecab/dic/open-jtalk/naist-jdic", "/usr/share/open-jtalk/dic", ...
        "/opt/homebrew/opt/open-jtalk/dic", "/usr/local/opt/open-jtalk/dic"], @isfolder);
    voice = firstExisting([globFiles("/usr/share/hts-voice/*/*.htsvoice"), ...
        globFiles("/usr/local/share/hts-voice/*/*.htsvoice"), ...
        globFiles("/opt/homebrew/opt/open-jtalk/voice/*/*.htsvoice")], @isfile);
    if dic ~= "" && voice ~= ""
        cmd = "open_jtalk -x " + dic + " -m " + voice + " -ow ""{out}"" ""{in}""";
        tool = "open_jtalk";
        return
    end
end
if lang == "en" && onPath("espeak-ng")
    cmd = "espeak-ng -v en-us -w ""{out}"" -f ""{in}""";
    tool = "espeak-ng";
end
end

function ok = onPath(name)
[st, ~] = system("command -v " + name);
ok = st == 0;
end

function f = firstExisting(cands, test)
f = "";
for c = cands
    if test(c), f = c; return; end
end
end

function f = globFiles(pattern)
d = dir(pattern);
f = string(fullfile({d.folder}, {d.name}));
if isempty(d), f = strings(1, 0); end
end
