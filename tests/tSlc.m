classdef tSlc < matlab.unittest.TestCase
    % TSLC  SlideCore (+slc) の単体テスト (台本・辞書・指し棒の印・画像の大きさ・tex のセリフ)
    %
    %   runtests("tests")
    %   VoicedSlide 1.3.1 の tests/tS2v.m から、+slc だけを使うものを移した (2026-10-20)。

    properties
        Dir
    end

    methods (TestClassSetup)
        function addPath(tc)
            root = fileparts(fileparts(mfilename("fullpath")));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(root));
        end
    end

    methods (TestMethodSetup)
        function makeTempDir(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Dir = string(f.Folder);
        end
        function japaneseUi(tc)
            prev = slc.uiLang(); slc.uiLang("ja");
            tc.addTeardown(@() slc.uiLang(prev));
        end
    end

    methods (Test)
        function listVoicesTable(tc)
            % 声の一覧 (0.17.0): いつも table (name, gender, language)。Windows 以外・ほかのエンジンは空。日本語の声が先
            for e = ["windows", "winrt", "pyopenjtalk"]
                V = slc.listVoices(e);
                tc.verifyClass(V, "table");
                tc.verifyEqual(string(V.Properties.VariableNames), ["name", "gender", "language"]);
                if height(V) > 1
                    ja = startsWith(V.language, "ja");
                    tc.verifyFalse(any(diff(double(ja)) > 0), e + ": 日本語の声が先");
                end
            end
            tc.verifyEmpty(slc.listVoices("pyopenjtalk"));
            if ispc, tc.verifyNotEmpty(slc.listVoices("windows"), "Windows 標準の声が 1 つは入っているはず"); end
        end

        function helpAssistant(tc)
            % ヘルプ・アシスト (0.10.0): マニュアルを節に分けて質問に近い節を探す、送る中身は質問と節だけ、ローカルだけの守り
            m = fullfile(tc.Dir, "MANUAL.md");
            writelines(["# マニュアル"; ""; "## 目次"; "1. 声"; ""; "## 1. 声"; "### 吹き込み"; ...
                "［● 録音］で自分の声を吹き込みます。吹き込みは takes フォルダに入ります。"; ""; ...
                "### 音声合成"; "設定の［音声合成エンジン］で声を選びます。"; ""; ...
                "## 2. 修了証"; "講師の鍵を作り、学務情報システムの CSV を集計します。"; "```"; "## コードの中の見出しは節にしない"; "```"], m);
            S = slc.helpIndex(m);
            tc.verifyEqual(string({S.title}), ["1. 声 > 吹き込み", "1. 声 > 音声合成", "2. 修了証"], "目次とコードの中は節にしない");
            hit = slc.helpSearch("自分の声で吹き込むには？", S, 2);
            tc.verifyEqual(hit(1), 1);
            hit = slc.helpSearch("学務情報システムの集計", S, 2);
            tc.verifyEqual(hit(1), 3);
            tc.verifyEmpty(slc.helpSearch("のには", S), "ひらがなだけでは探さない");
            % AI に渡すのは段落だけ (0.10.2): 箇条書きは 1 項目ずつ、表は見出しの行付きで 1 行ずつ。点の付かない段落は入れない
            T = struct("title", "3. 設定", "text", join(["読み上げの設定です。"; ""; ...
                "- **発表者**: 自分で話します。"; "- **吹き込み**: 設定［代理モードの声］を「吹き込み」にすると、録った自分の声で読みます。"; "  続きの行も同じ項目です。"; ""; ...
                "| 項目 | 既定 |"; "|---|---|"; "| 代理モードの声 | 音声合成 |"; "| ロゴ | 左下 |"], newline), "chars", 0);
            P = slc.helpPassages("自分の声で代理モードを読ませるには", T);
            tc.verifyTrue(startsWith(P(1).text, "- **吹き込み**") && contains(P(1).text, "続きの行"), P(1).text);
            tc.verifyEqual(P(1).title, "3. 設定");
            tc.verifyTrue(any(contains([P.text], "| 項目 | 既定 |" + newline + "| 代理モードの声 |")), "表の行には見出しの行を付ける");
            tc.verifyFalse(any(contains([P.text], "ロゴ")), "関係の無い行は入れない");
            tc.verifyLessThanOrEqual(numel(slc.helpPassages("設定 代理モード 吹き込み 発表者", T, 2)), 2);
            tc.verifyEmpty(slc.helpPassages("修了証", T));
            % 検索だけのときは表を読みやすい行に (2026-12-24): 見出しを各行に付け、区切りの行と縦棒・太字の印を出さない
            L = slc.helpPlain(T.text);
            tc.verifyTrue(any(L == "・代理モードの声 — 既定: 音声合成"), join(L, newline));
            tc.verifyFalse(any(contains(L, ["|", "**", "---"])), join(L, newline));
            tc.verifyTrue(any(L == "- 発表者: 自分で話します。") && any(L == "読み上げの設定です。"));
            L = slc.helpPlain(P(contains([P.text], "| 項目 |")).text);   % helpPassages の段落 (区切りの行が無い) でも、最初の行は見出し
            tc.verifyEqual(L, "・代理モードの声 — 既定: 音声合成");
            slc.uiLang("en"); c = onCleanup(@() slc.uiLang("ja"));
            tc.verifyEqual(slc.tr("キーの入れ方…"), "How to set the key…");
            tc.verifyTrue(contains(sprintf(slc.tr("単独アプリでは MATLAB の保管庫が使えないので、API キーは環境変数 %s から読みます。\n\nWindows では、コマンドプロンプトで\n    setx %s ""(キー)""\nと打ってから、このアプリを起動し直してください。\nキーは PC のユーザーの環境変数に残ります。共用の PC では入れず、使わなくなったら setx %s """" で消してください。\n\n今は %s"), "K", "K", "K", "set."), 'setx K "(key)"'));
            clear c
            req = slc.helpAsk("吹き込みは？", S(1), "anthropic", DryRun=true, App="VoicedSlide");
            tc.verifyEqual(req.model, "claude-opus-5-5"); tc.verifyEqual(req.url, "https://api.anthropic.com/v1/messages");
            tc.verifyTrue(contains(req.user, "<question>" + newline + "吹き込みは？") && contains(req.user, "takes フォルダ"));
            tc.verifyFalse(contains(req.user, "音声合成エンジン"), "選んだ節だけを送る");
            tc.verifyTrue(contains(req.system, "VoicedSlide") && contains(req.system, "日本語で答えて"));
            req = slc.helpAsk("q", S(1), "openai", DryRun=true, Lang="en");
            tc.verifyEqual(req.model, "gpt-4.1"); tc.verifyTrue(contains(req.system, "Answer in English"));
            tc.verifyError(@() slc.helpAsk("q", S(1), "anthropic", LocalOnly=true), "slc:localOnly");
            tc.verifyError(@() slc.helpAsk("q", S(1), "openai", LocalOnly=true), "slc:localOnly");
            req = slc.helpAsk("q", S(1), "gemini", DryRun=true);
            tc.verifyEqual(req.model, "gemini-2.5-flash");
            tc.verifyEqual(req.url, "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent");
            tc.verifyError(@() slc.helpAsk("q", S(1), "gemini", LocalOnly=true), "slc:localOnly");
            % PC の中の Ollama があれば、実際に答えさせる (無ければ飛ばす)
            try, r = webread("http://localhost:11434/api/tags", weboptions(Timeout=3)); catch, r = []; end
            tc.assumeTrue(~isempty(r) && ~isempty(r.models), "Ollama がありません");
            [a, info] = slc.helpAsk("吹き込みはどこに入りますか？", S(1), "ollama");
            tc.verifyEqual(info.provider, "ollama");
            tc.verifyTrue(contains(a, "takes"), a);
        end

        function mixBgmAndEffects(tc)
            % BGM と効果音 (0.11.0): 内蔵の効果音、BGM の大きさ・繰り返し・フェード・ダッキング、効果音のピーク
            fs = 48000;
            for n = ["chime", "click", "pop"]
                y = slc.soundEffect(n, fs);
                tc.verifyEqual(max(abs(y)), 1, AbsTol=1e-12);
                tc.verifyLessThan(numel(y) / fs, 1);
                tc.verifyEqual(y, slc.soundEffect(n, fs), "毎回同じ音");
            end
            voice = zeros(10 * fs, 1);
            song = 0.3 * sin(2 * pi * 440 * (0:3 * fs - 1)' / fs);                  % 全体 (10 秒) より短い曲
            ev = struct(t={7, 9.95}, y={slc.soundEffect("chime", fs), slc.soundEffect("pop", fs)});
            [mix, bgm, sfx] = slc.mixAudio(voice, fs, Bgm=song, Speech=[2 5], Effects=ev);
            tc.verifyEqual([numel(mix), numel(bgm), numel(sfx)], [1 1 1] * 10 * fs);
            lv = @(a, b) 20 * log10(rms(bgm(round(a * fs):round(b * fs))));
            tc.verifyEqual(lv(6, 6.5), -32, AbsTol=0.5);                                % BgmLevel (繰り返した所も)
            tc.verifyEqual(lv(3, 4), -42, AbsTol=0.5);                                  % 話している間は BgmDuck だけ下げる
            tc.verifyEqual(lv(7.55, 7.85), -42, AbsTol=0.5);                            % 効果音の間も (正弦波のつなぎ目 6.75〜7.5 秒は打ち消し合うので外す)
            tc.verifyLessThan(abs(bgm(1)), 1e-3);                                       % 始めと終わりはフェード
            tc.verifyLessThan(abs(bgm(end)), 1e-3);
            tc.verifyEqual(20 * log10(max(abs(sfx))), -18, AbsTol=0.01);               % EffectLevel
            tc.verifyEqual(mix, voice + bgm + sfx, AbsTol=1e-12);
            [~, bgm2] = slc.mixAudio(voice, fs, Bgm=song, BgmLoop=false, BgmFade=0, BgmDuck=0);
            tc.verifyEqual(bgm2(4 * fs:end), zeros(6 * fs + 1, 1));                     % 繰り返さなければ曲の後は無音
            seg = 4 * fs + (1:2 * fs)';                                                 % 一部だけ (1 枚の試聴, 0.12.0): 全体の同じ所と同じ
            [~, part] = slc.mixAudio(voice(seg), fs, Bgm=song, Speech=[2 5] - 4, Offset=4, Total=10);
            tc.verifyEqual(part, bgm(seg), AbsTol=1e-9);
            [~, part] = slc.mixAudio(voice(1:fs), fs, Bgm=song, Offset=9, Total=Inf);
            tc.verifyGreaterThan(abs(part(end - 10)), 0, "Total=Inf なら終わりでフェードしない");
            loud = slc.mixAudio(0.9 * ones(fs, 1), fs, Bgm=ones(fs, 1), BgmLevel=-3);
            tc.verifyLessThanOrEqual(max(abs(loud)), 0.99 + 1e-12);                     % 音割れしない
            d = fullfile(tc.Dir, "sounds"); mkdir(d);                                   % 登録した効果音 (0.12.0): ファイル名が名前
            audiowrite(fullfile(d, "door-1.wav"), 0.1 * song(1:fs), fs);
            audiowrite(fullfile(d, "chime.wav"), song(1:fs), fs);                      % 内蔵と同じ名前は使わない
            writelines("x", fullfile(d, "memo.txt")); writelines("x", fullfile(d, "bad name.wav"));
            [names, files] = slc.soundNames(d);
            tc.verifyEqual(names, ["chime", "click", "pop", "door-1"]);
            tc.verifyEqual(files("door-1"), string(fullfile(d, "door-1.wav")));
            y = slc.soundEffect("door-1", fs, Dir=d); ref = song(1:fs) / max(abs(song(1:fs)));
            tc.verifyEqual(y(1:end - 200), ref(1:end - 200), AbsTol=5e-3);              % 最後の 2 ms はフェード。16 bit に丸めた分の誤差
            tc.verifyEqual(slc.soundEffect("chime", fs, Dir=d), slc.soundEffect("chime", fs));
            tc.verifyError(@() slc.soundEffect("none", fs, Dir=d), "slc:soundName");
            tc.verifyEqual(slc.soundNames(""), ["chime", "click", "pop"]);
            f = fullfile(tc.Dir, "song.wav"); audiowrite(f, [song, song], 44100);       % ステレオ・別の周波数
            tc.verifyEqual(numel(slc.readAudio(f, fs)), numel(song) * fs / 44100, AbsTol=2);
            tc.verifyError(@() slc.readAudio(fullfile(tc.Dir, "none.wav"), fs), "slc:audioFile");
        end

        function takeAudioAndWords(tc)
            % 吹き込み (0.9.0 で VoicedSlide から移した): 前後の無音を切り、クリックの時刻をずらす。文字起こしの語をセリフの文字位置に合わせる
            fs = 16000; d = fullfile(tc.Dir, "takes"); mkdir(d);
            t = (0:1/fs:1.0 - 1/fs)';
            voice = 0.3 * sin(2 * pi * 220 * t) .* (mod(t, 0.25) < 0.18);
            x = [zeros(round(0.8 * fs), 1); voice; zeros(round(1.2 * fs), 1)];       % 無音 0.8 秒 + 声 1 秒 + 無音 1.2 秒
            f = slc.takeFile(d, 3);
            audiowrite(f.wav, x, fs);
            writelines(["time,x,y"; "0.2,0.1,0.1"; "1.0,0.5,0.5"; "2.9,0.9,0.9"], f.clicks);
            [y, clicks, found, offset] = slc.takeAudio(d, 3, fs);
            tc.verifyTrue(found);
            tc.verifyEqual(offset, 0.8 - 0.15, AbsTol=0.03);                          % 話し始めの 0.15 秒前から
            tc.verifyEqual(numel(y) / fs, 0.93 + 0.15 + 0.25, AbsTol=0.05);            % 最後の声 (0.93 秒) の 0.25 秒後まで
            tc.verifyEqual(clicks(:, 1)', [0, 1.0 - offset, numel(y) / fs], AbsTol=0.03);   % 話す前は先頭、後は末尾に
            tc.verifyEqual(clicks(:, 2:3), [0.1 0.1; 0.5 0.5; 0.9 0.9]);
            tc.verifyLessThan(max(abs(y)), 1);
            [~, ~, found2] = slc.takeAudio(d, 4, fs); tc.verifyFalse(found2);
            % 語の時刻: 文字起こし (json。作ってあれば whisper は走らない) の語を順にセリフの中で探す
            cfg = slc.defaultConfig(); cfg.asrEngine = "whispercpp";
            plain = "これは Wavelet 変換の例です。次に画像の復元を説明します。";
            W = {"これは", 1.0; "wave", 1.4; "let", 1.6; "変換", 1.9; "の例です", 2.2; "つぎに", 2.8; "画像", 3.1; "の復元", 3.4};
            words = cellfun(@(w, s) struct("word", char(w), "start", s, "end", s + 0.2), W(:, 1), W(:, 2));
            seg = struct("start", 1.0, "end", 3.8, "text", '…', "words", words);
            tdir = fullfile(d, "transcripts"); mkdir(tdir); pause(1.1);                   % wav より新しい json
            writelines(jsonencode(struct(segments=seg)), fullfile(tdir, "slide03.json"));
            [wt, file] = slc.takeWords(d, 3, plain, cfg, fs);                         % json が wav より新しいので文字起こしは走らない
            tc.verifyEqual(file, fullfile(tdir, "slide03.json"));
            tc.verifyEqual(wt(:, 1)', [1, 5, 9, 13, 15, 22, 24], "英字は小文字で、「つぎに」は漢字と合わないので飛ばす");
            tc.verifyEqual(wt(:, 2)', [1.0, 1.4, 1.6, 1.9, 2.2, 3.1, 3.4], AbsTol=1e-9);   % 文字起こしの時刻そのまま (無音を切った音声に対して)
            tc.verifyEqual(slc.markTime(13, wt, strlength(plain), 4), 1.9, AbsTol=1e-9);
            tc.verifyEmpty(slc.takeWords(d, 4, plain, cfg, fs));                            % 吹き込みが無い
            cfg.asrEngine = "auto"; cfg.whisperCpp = fullfile(tc.Dir, "nowhisper");
            delete(fullfile(tdir, "slide03.json"));
            if slc.findWhisper(cfg) == ""                                                 % この PC に whisper.cpp が無いときだけ
                tc.verifyEmpty(slc.takeWords(d, 3, plain, cfg, fs), "auto で whisper.cpp が無ければ (MATLAB の Whisper は遅いので) 使わない");
            end
            cfg.whisperVad = "none"; [~, ~, vad] = slc.findWhisper(cfg); tc.verifyEqual(vad, "");   % VAD を使わない指定
        end

        function cryptFileRoundTrip(tc)
            % 合言葉での暗号化 (学習用の声を運ぶ。0.8.0): 区切りをまたいで元に戻る・合言葉の違い・1 バイトの書き換え・切り詰め・空のファイル。
            % 途中のファイルと見えない窓を残さない
            a = fullfile(tc.Dir, "a.bin"); x = randi([0 255], 1, round(2.5 * 2^16), "uint8"); writeBytes(a, x);
            e = fullfile(tc.Dir, "a.enc"); b = fullfile(tc.Dir, "b.bin");
            nFig = numel(findall(groot, "Type", "figure"));
            slc.cryptFile("encrypt", a, e, Passphrase="合言葉", ChunkSize=2^16, Iterations=1000);
            z = readBytes(e);
            tc.verifyEqual(char(z(1:7)), 'SLCENC1');
            tc.verifyFalse(contains(char(z), "合言葉"));
            slc.cryptFile("decrypt", e, b, Passphrase="合言葉");
            tc.verifyEqual(readBytes(b), x);
            if ~ispc, [~, m] = system(sprintf('stat -c %%a "%s"', e)); tc.verifyEqual(strtrim(string(m)), "600"); end
            c = fullfile(tc.Dir, "c.bin");
            tc.verifyError(@() slc.cryptFile("decrypt", e, c, Passphrase="ちがう"), "slc:cryptAuth");
            tc.verifyFalse(isfile(c) || isfile(c + ".part"), "開けなかった中身を残さない");
            t = z; t(end - 10) = bitxor(t(end - 10), 1); writeBytes(fullfile(tc.Dir, "t.enc"), t);
            tc.verifyError(@() slc.cryptFile("decrypt", fullfile(tc.Dir, "t.enc"), c, Passphrase="合言葉"), "slc:cryptAuth");
            nl = find(z == 10, 2); first = nl(2) + 4 + 2^16 + 16;
            writeBytes(fullfile(tc.Dir, "cut.enc"), z(1:first));                % 1 つ目の区切りだけ (残りを切り落とした)
            tc.verifyError(@() slc.cryptFile("decrypt", fullfile(tc.Dir, "cut.enc"), c, Passphrase="合言葉"), "slc:cryptAuth");
            tc.verifyError(@() slc.cryptFile("decrypt", a, c, Passphrase="合言葉"), "slc:cryptFormat");
            writeBytes(fullfile(tc.Dir, "empty.bin"), uint8([]));
            slc.cryptFile("encrypt", fullfile(tc.Dir, "empty.bin"), fullfile(tc.Dir, "empty.enc"), Passphrase="p", Iterations=1000);
            slc.cryptFile("decrypt", fullfile(tc.Dir, "empty.enc"), fullfile(tc.Dir, "empty2.bin"), Passphrase="p");
            tc.verifyEmpty(readBytes(fullfile(tc.Dir, "empty2.bin")));
            tc.verifyEqual(numel(findall(groot, "Type", "figure")), nFig, "見えない窓を残さない");
        end

        function signAndVerifyFile(tc)
            % 書き出したファイルの署名 (1.0.0): 鍵を作る・署名する・確かめる。書き換え・別の鍵・合言葉の違いを見破る。
            % ページの SHA-256 が OS の道具と同じ値になる。見えない窓を残さない
            nFig = numel(findall(groot, "Type", "figure"));
            kd = fullfile(tc.Dir, "keys");
            [pub, priv, fp] = slc.signKeys(kd, "taro", Author="山田 太郎", Passphrase="合言葉", Iterations=1000);
            tc.verifyTrue(isfile(pub) && isfile(priv));
            tc.verifyMatches(fp, "^([0-9A-F]{4}-){7}[0-9A-F]{4}$");
            tc.verifyFalse(contains(fileread(priv), "pkcs8"), "合言葉で包んだ秘密鍵に、包んでいない形を残さない");
            tc.verifyFalse(contains(fileread(pub), "enc"));
            if ~ispc, [~, m] = system(sprintf('stat -c %%a "%s"', priv)); tc.verifyEqual(strtrim(string(m)), "600"); end
            tc.verifyError(@() slc.signKeys(kd, "taro"), "slc:signKeys");
            a = fullfile(tc.Dir, "講義.pdf"); x = randi([0 255], 1, round(2.5 * 2^16) + 7, "uint8"); writeBytes(a, x);
            tc.verifyEqual(slc.verifyFile(a).reason, "nosig");
            tc.verifyError(@() slc.signFile(a, priv, Passphrase="ちがう"), "slc:signPass");
            tc.verifyError(@() slc.signFile(a, pub), "slc:signKey");
            s = slc.signFile(a, priv, Passphrase="合言葉", App="Test 1.0");
            tc.verifyEqual(s, a + ".slcsig");
            j = jsondecode(fileread(s, Encoding="UTF-8"));
            tc.verifyEqual(j.size, numel(x)); tc.verifyEqual(string(j.author), "山田 太郎"); tc.verifyEqual(string(j.file), "講義.pdf");
            if isunix
                [~, o] = system(sprintf('sha256sum "%s" 2>/dev/null || shasum -a 256 "%s"', a, a));
                tc.verifyEqual(string(j.sha256), extractBefore(string(strtrim(o)), 65));
            end
            x1 = slc.signRun("verify", struct(sig=string(fileread(s, Encoding="UTF-8")), expect=""), File=a, Hash="page", ChunkSize=2^16);
            tc.verifyTrue(x1.ok, "ページでの SHA-256 (区切りをまたぐ) でも同じ");
            tc.verifyFalse(contains(fileread(s), "E+"), "大きさは整数で書く");
            r = slc.verifyFile(a);
            tc.verifyTrue(r.ok); tc.verifyEmpty(r.keyMatch); tc.verifyEqual(r.fingerprint, fp); tc.verifyEqual(r.app, "Test 1.0");
            r = slc.verifyFile(a, Key=lower(strrep(fp, "-", " ")));     % 指紋は区切りと大文字・小文字を問わない
            tc.verifyTrue(r.ok && r.keyMatch);
            tc.verifyTrue(slc.verifyFile(a, s, Key=pub).ok);
            b = fullfile(tc.Dir, "renamed.pdf"); copyfile(a, b);        % 名前を変えても確かめられる
            tc.verifyTrue(slc.verifyFile(b, s).ok);
            [~, ~, fp2] = slc.signKeys(kd, "other", Author="山田 太郎");   % 同じ名前を名乗る別の鍵
            r = slc.verifyFile(a, Key=fp2);
            tc.verifyFalse(r.ok); tc.verifyEqual(r.reason, "key"); tc.verifyFalse(r.keyMatch);
            y = x; y(100) = bitxor(y(100), 1); writeBytes(b, y);         % 1 バイトの書き換え
            tc.verifyEqual(slc.verifyFile(b, s).reason, "hash");
            writeBytes(b, x(1:end - 1));
            tc.verifyEqual(slc.verifyFile(b, s).reason, "size");
            t = fullfile(tc.Dir, "t.slcsig"); j2 = j; j2.author = "別の人";  % 署名のファイルの書き換え
            writelines(string(jsonencode(j2)), t, Encoding="UTF-8");
            tc.verifyEqual(slc.verifyFile(a, t).reason, "signature");
            writelines("{}", t);
            tc.verifyEqual(slc.verifyFile(a, t).reason, "format");
            e = fullfile(tc.Dir, "empty.bin"); writeBytes(e, uint8([]));  % 空のファイル
            slc.signFile(e, fullfile(kd, "other_sign_private.json"));
            tc.verifyTrue(slc.verifyFile(e, Key=fp2).ok);
            tc.verifyEqual(numel(findall(groot, "Type", "figure")), nFig, "見えない窓を残さない");
        end

        function signOutputsWithSetting(tc)
            % 書き出しの署名 (1.0.0): この PC の設定 (slc.signSetting) が入っていれば、書き出したファイルの横に .slcsig を作る。
            % 利用者の設定と鍵の置き場所は使わない (環境変数で別のグループ・別のフォルダに)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            grp = "SlideCoreTestSign" + string(feature("getpid"));
            tc.applyFixture(EnvironmentVariableFixture("SLC_SIGN_GROUP", grp));
            tc.applyFixture(EnvironmentVariableFixture("SLC_KEYS_DIR", fullfile(tc.Dir, "keys")));
            tc.addTeardown(@() rmGroup(grp));
            tc.addTeardown(@() slc.signOutputs("forget"));
            tc.verifyEqual(slc.userKeysDir(), string(fullfile(tc.Dir, "keys")));
            a = fullfile(tc.Dir, "out.html"); writeText(a, "<p>x</p>"); b = fullfile(tc.Dir, "out.pdf"); writeText(b, "pdf");
            s = slc.signSetting();
            tc.verifyFalse(s.enabled); tc.verifyFalse(s.hasKey);
            tc.verifyFalse(ispref(grp), "読むだけでは設定を書かない");
            [sg, msgs] = slc.signOutputs([a b], App="T 1");
            tc.verifyEmpty(sg); tc.verifyEmpty(msgs); tc.verifyFalse(isfile(a + ".slcsig"));       % 切ってあれば何もしない
            slc.signSetting(Enabled=true);
            [sg, msgs] = slc.signOutputs(a);
            tc.verifyEmpty(sg); tc.verifySubstring(msgs(1), slc.tr("署名の鍵がありません"));          % 鍵が無ければ知らせるだけ (止めない)
            [~, priv, fp] = slc.signKeys(slc.userKeysDir(), "t", Author="T", Passphrase="pw", Iterations=1000);
            s = slc.signSetting(KeyFile=priv);
            tc.verifyTrue(s.hasKey && s.wrapped); tc.verifyEqual(s.fingerprint, fp); tc.verifyEqual(s.author, "T");
            [sg, msgs] = slc.signOutputs([a; b; fullfile(tc.Dir, "none.mp4"); string(tc.Dir)], App="T 1", Passphrase="pw");
            tc.verifyEqual(sg, [a; b] + ".slcsig"); tc.verifySubstring(msgs(1), fp);
            r = slc.verifyFile(a, Key=fp); tc.verifyTrue(r.ok); tc.verifyEqual(r.app, "T 1");
            delete(sg(1)); delete(sg(2));
            sg = slc.signOutputs([a; a + ".slcsig"]);                   % 合言葉は覚えている (聞かない)。.slcsig には付けない
            tc.verifyEqual(sg, a + ".slcsig");
            slc.signOutputs("forget");
            [sg, msgs] = slc.signOutputs(b, Passphrase="bad");
            tc.verifyEmpty(sg); tc.verifyNumElements(msgs, 1);          % 合言葉が違っても止めない
            fig = slc.signWindow(App="Test"); tc.addTeardown(@() delete(fig(isvalid(fig))));
            box = findall(fig, "Type", "uicheckbox"); fld = findall(fig, "Type", "uieditfield");
            tc.verifyTrue(any(arrayfun(@(c) c.Value, box)));
            tc.verifyTrue(any(string({fld.Value}) == fp), "窓に鍵の指紋が出る");
            delete(fig);
            function rmGroup(g), if ispref(g), rmpref(g); end, end
        end

        function pyopenjtalkVoices(tc)
            % pyopenjtalk の声 (Mei / 男性の M001) を選べる (0.6.0)。入っていない PC では飛ばす
            cfg = slc.defaultConfig(); cfg.ttsEngine = "pyopenjtalk";
            [py, script, ~, why] = slc.findPyOpenJTalk(cfg);
            tc.verifyTrue(isfile(script));
            tc.assumeTrue(py ~= "", why);
            [y1, ~] = slc.synthesize("こんにちは。", cfg, 1);
            cfg.ojtVoice = "m001"; [~, ~, vf, why2] = slc.findPyOpenJTalk(cfg);
            tc.assumeTrue(vf ~= "", why2);
            [y2, ~] = slc.synthesize("こんにちは。", cfg, 1);
            tc.verifyGreaterThan(numel(y1), 1000); tc.verifyGreaterThan(numel(y2), 1000);
            tc.verifyNotEqual(numel(y1), numel(y2));                    % 別の声 (長さが違う)
            tc.verifySubstring(slc.ojtCredit(cfg), "NIT ATR503 M001");
        end

        function pyopenjtalkLongSentence(tc)
            % M001 で長い文の終わりが伸びない (0.13.0: 長い息継ぎの区切りを「、」で分ける。0.13.1: 複合の助詞の途中で切らない)
            cfg = slc.defaultConfig(); cfg.ttsEngine = "pyopenjtalk"; cfg.ojtVoice = "m001";
            [py, ~, vf, why] = slc.findPyOpenJTalk(cfg);
            tc.assumeTrue(py ~= "" && vf ~= "", why);
            y = slc.synthesize("コードの整理や論文用スクリプトの整備を並行して進められます。", cfg, 1);
            tc.verifyLessThan(numel(y) / cfg.sampleRate, 8);                % 分けないと 11.9 秒
            tool = fullfile(slc.coreRoot(), "tools", "openjtalk_tts.py");
            [st, out] = system(sprintf('"%s" -I -X utf8 -c "import sys; sys.path.insert(0, r''%s''); import pyopenjtalk, openjtalk_tts as t; print(t.split_long(''それではここまで説明してきた内容についてわからないところや質問はありますか？'', pyopenjtalk))"', ...
                py, fileparts(tool)));
            tc.verifyEqual(st, 0, out);
            tc.verifySubstring(string(out), "について");                  % 「内容に、ついて」にしない
                                                                          % (-X utf8: Windows の Python は既定で Shift_JIS で書き、MATLAB は UTF-8 で読む)
        end

        function kokoroEnglish(tc)
            % Kokoro (英語の音声合成) が入っていれば、英語の文を WAV にできる (0.5.0)
            cfg = slc.defaultConfig(); cfg.ttsEngine = "kokoro";
            [root, ~, script] = slc.findKokoro(cfg);
            tc.verifyTrue(isfile(script));
            tc.assumeTrue(root ~= "", "Kokoro が入っていない PC");
            [y, ~] = slc.synthesize("Hello. This is a test.", cfg, 1);
            tc.verifyGreaterThan(numel(y) / cfg.sampleRate, 1);
            tc.verifyLessThan(numel(y) / cfg.sampleRate, 6);
        end

        function emojiInScript(tc)
            % 台本のセリフの絵文字 (4 バイトの UTF-8) が化けない (0.3.0。fileread は 0x1A にしていた)
            f = fullfile(tc.Dir, "e.md");
            fid = fopen(f, "w", "n", "UTF-8"); fprintf(fid, "%s", "# slide 1" + newline + "こんにちは🗣 です🔒。"); fclose(fid);
            S = slc.readScript(f, 1);
            tc.verifyEqual(S.text(1), "こんにちは🗣 です🔒。");
            tc.verifyFalse(contains(slc.readText(f), char(26)));
            b = fullfile(tc.Dir, "bom.txt"); fid = fopen(b, "w"); fwrite(fid, uint8([239 187 191 97 98])); fclose(fid);
            tc.verifyEqual(slc.readText(b), "ab");                            % BOM は外す
            % CSV (辞書・台本・指し棒) も: readtable は 4 バイトの文字を落とす
            c = fullfile(tc.Dir, "d.csv");
            fid = fopen(c, "w", "n", "UTF-8"); fprintf(fid, "%s", "from,to" + newline + "🗣,こえ" + newline + """a, b"",""q""""x""""""" + newline); fclose(fid);
            D = slc.readDict(c);
            tc.verifyEqual(D.from', ["🗣", "a, b"]); tc.verifyEqual(D.to', ["こえ", "q""x"""]);
            sc = fullfile(tc.Dir, "s.csv");
            fid = fopen(sc, "w", "n", "UTF-8"); fprintf(fid, "%s", "slide,text,rate" + newline + "1,やあ🔒,1.2" + newline + "2,ふたつ," + newline); fclose(fid);
            S2 = slc.readScript(sc, 2);
            tc.verifyEqual(S2.text', ["やあ🔒", "ふたつ"]); tc.verifyEqual(S2.rate(1), 1.2);
        end

        function dataFolders(tc)
            % データのファイルは slc.coreRoot から引く (単独アプリでは場所が違う。MATLAB では +slc の 1 つ上)
            r = slc.coreRoot();
            tc.verifyTrue(isfile(fullfile(r, "latex", "s2vnarration.sty")));
            tc.verifyTrue(isfile(fullfile(r, "+slc", "winrtTts.ps1")));
            tc.verifyTrue(isfile(fullfile(r, "resources", "i18n_en.csv")));
            tc.verifyEqual(slc.deployedRoot(fullfile("latex", "nothing.sty"), "x"), "x");   % MATLAB では fallback のまま
        end

        function addonsRegisterAndUse(tc)
            % アドオン: ひな形・登録・一覧・アプリごとの絞り込み・設定の値・TeX の検索先・取り込み・外す・壊れたもの
            % 利用者の登録 (getpref("SlideCore")) と取り込み先は使わない
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            grp = "SlideCoreTest" + string(matlabProcessID);
            tc.applyFixture(EnvironmentVariableFixture("SLC_ADDONS_GROUP", grp));
            tc.applyFixture(EnvironmentVariableFixture("SLC_ADDONS_DIR", fullfile(tc.Dir, "imported")));
            tc.applyFixture(EnvironmentVariableFixture("SLC_ADDONS", ""));
            tc.addTeardown(@() rmpref(grp));
            tc.addTeardown(@() slc.addons(Refresh=true));
            tc.verifyEmpty(slc.addons(Refresh=true));
            tc.verifyEmpty(slc.addonDirs("latex"));
            tc.verifyFalse(ispref(grp, "addons"), "読むだけでは MATLAB の設定を作らない");

            f = slc.newAddon("lab1", Folder=tc.Dir, Name="研究室", Apps="AnimatedSlide", Register=true);
            tc.verifyTrue(isfile(fullfile(f, "slideaddon.json")));
            writeText(fullfile(f, "settings.json"), ["{""AnimatedSlide"": {""shareLink"": ""L1""},", """*"": {""x"": 2, ""shareLink"": ""ALL""}}"]);
            writeText(fullfile(f, "latex", "labtheme.sty"), "\ProvidesPackage{labtheme}");
            A = slc.addons(Refresh=true);
            tc.verifyEqual([A.id], "lab1");
            tc.verifyEqual(A.name, "研究室");
            tc.verifyEqual(sort(A.provides), sort(["characters", "plugins", "latex", "settings"]));
            tc.verifyEmpty(slc.addons(App="VoicedSlide"), "apps にないアプリには出さない");
            tc.verifyEqual(slc.addonSetting("AnimatedSlide", "shareLink", ""), "L1");
            tc.verifyEqual(slc.addonSetting("AnimatedSlide", "x", 0), 2, "アプリになければ ""*""");
            tc.verifyEqual(slc.addonSetting("VoicedSlide", "shareLink", "none"), "none");
            tc.verifyEqual(slc.addonDirs("latex", "AnimatedSlide"), string(fullfile(f, "latex")));
            tc.verifyEqual(slc.addonDirs("characters", "VoicedSlide"), strings(0, 1));

            % TeX の検索先 (組版はしない: latexmk の代わりに TEXINPUTS を書き出すだけのコマンド)
            if isunix
                fake = fullfile(tc.Dir, "fakelatexmk"); writeText(fake, ["#!/bin/sh", "echo ""$TEXINPUTS"" > texinputs.txt", "touch t.pdf"]);
                system("chmod +x " + fake); writeText(fullfile(tc.Dir, "t.tex"), "x");
                slc.compileTex(fullfile(tc.Dir, "t.tex"), fake);
                ti = strtrim(fileread(fullfile(tc.Dir, "texinputs.txt")));
                tc.verifyTrue(contains(ti, string(fullfile(f, "latex")) + "//"), ti);
                tc.verifyTrue(contains(ti, string(fullfile(slc.coreRoot(), "latex")) + "//"), ti);
            end

            % 同じ id は登録できない。壊れたものは All=true でだけ見える
            f2 = slc.newAddon("lab1", Folder=fullfile(tc.Dir, "other"));
            tc.verifyError(@() slc.addAddon(f2), "slc:addon");
            bad = fullfile(tc.Dir, "bad"); mkdir(bad); writeText(fullfile(bad, "slideaddon.json"), "{""id"": ""1x""}");
            tc.verifyError(@() slc.addAddon(bad), "slc:addon");
            future = slc.newAddon("future", Folder=tc.Dir);
            writeText(fullfile(future, "slideaddon.json"), "{""id"": ""future"", ""minCore"": ""99.0.0""}");
            slc.addonPaths([slc.addonPaths(); future]);
            A = slc.addons(Refresh=true, All=true);
            tc.verifyEqual([A.ok], [true false]);
            tc.verifyTrue(contains(A(2).problem, "99.0.0"));
            tc.verifyEqual([slc.addons().id], "lab1");

            % 取り込み (zip → 取り込み先)。同じ id は Replace=true のときだけ
            z = fullfile(tc.Dir, "lab2.zip");
            f3 = slc.newAddon("lab2", Folder=fullfile(tc.Dir, "src"));
            zip(z, "lab2", fullfile(tc.Dir, "src"));
            a = slc.importAddon(z);
            tc.verifyEqual(a.id, "lab2");
            tc.verifyTrue(isfolder(fullfile(tc.Dir, "imported", "lab2")));
            tc.verifyError(@() slc.importAddon(z), "slc:addonExists");
            slc.importAddon(z, Replace=true);
            tc.verifyEqual(sort([slc.addons(Refresh=true).id]), ["lab1", "lab2"]);
            tc.verifyTrue(isfolder(f3));

            % 外す (フォルダは残す)
            slc.removeAddon("lab1");
            tc.verifyEqual([slc.addons().id], "lab2");
            tc.verifyTrue(isfolder(f));
            tc.verifyError(@() slc.removeAddon("lab2"), "slc:addon", "取り込んだものは登録ではない");
        end

        function addonWindowLists(tc)
            % アドオンの窓: 一覧に出る (使えないものも)。このアプリに使わないものは状態でわかる
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            grp = "SlideCoreTest" + string(matlabProcessID);
            tc.applyFixture(EnvironmentVariableFixture("SLC_ADDONS_GROUP", grp));
            tc.applyFixture(EnvironmentVariableFixture("SLC_ADDONS_DIR", fullfile(tc.Dir, "imported")));
            tc.applyFixture(EnvironmentVariableFixture("SLC_ADDONS", ""));
            tc.addTeardown(@() rmpref(grp));
            tc.addTeardown(@() slc.addons(Refresh=true));
            slc.newAddon("forVs", Folder=tc.Dir, Apps="VoicedSlide", Register=true);
            slc.newAddon("forAll", Folder=tc.Dir, Register=true);
            n = 0;
            fig = slc.addonWindow(App="AnimatedSlide", OnChange=@() count());
            tc.addTeardown(@() delete(fig(isvalid(fig))));
            t = findall(fig, Type="uitable");
            tc.verifyEqual(string(t.Data(:, 2))', ["forVs", "forAll"]);
            tc.verifyEqual(string(t.Data(:, 6))', [slc.tr("このアプリには使わない"), slc.tr("使える")]);
            tc.verifyEqual(n, 0, "開いただけでは OnChange を呼ばない");
            function count(), n = n + 1; end
        end

        function checkPublicFindsPrivate(tc)
            % tools/checkPublic: git に入るファイルの名前 (CLAUDE.md・似顔絵) と中身 (共有リンク) を見つける。.gitignore のものは見ない
            [st, ~] = system("git --version"); tc.assumeEqual(st, 0, "git がありません");
            root = fileparts(fileparts(mfilename("fullpath")));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, "tools")));
            r = fullfile(tc.Dir, "repo"); mkdir(r);
            system(sprintf('git -C "%s" init -q', r));
            writeText(fullfile(r, "a.m"), "x = 1;");
            [bad, ~] = checkPublic(r, Error=false);
            tc.verifyEmpty(bad);
            writeText(fullfile(r, "CLAUDE.md"), "memo");
            writeText(fullfile(r, "README.md"), "https://drive.mathworks.com/" + "sharing/abc");
            mkdir(fullfile(r, "c", "presenter_muramatsu")); writeText(fullfile(r, "c", "presenter_muramatsu", "x.json"), "{}");
            writeText(fullfile(r, "b.m"), "% 先生" + "の希望");
            [bad, notes] = checkPublic(r, Error=false);
            tc.verifyEqual(numel(bad), 3, strjoin(bad, " | "));
            tc.verifyEqual(numel(notes), 1);
            tc.verifyError(@() checkPublic(r), "slc:checkPublic");
            writeText(fullfile(r, ".gitignore"), ["CLAUDE.md", "c/"]);
            [bad, ~] = checkPublic(r, Error=false);
            tc.verifyEqual(bad, "README.md (drive.mathworks.com/" + "sharing)", ".gitignore のものは見ない");
        end

        function configAndProject(tc)
            % 共通の設定: 既定値、アプリの既定値を渡して読む (知らない項目は捨てる・相対パスを戻す)、版と文書
            cfg = slc.defaultConfig();
            tc.verifyTrue(all(isfield(cfg, ["pdfFile", "ttsEngine", "voice", "pointerMode", "audioLang", "subLangs", "uiLang", "fps"])));
            tc.verifyFalse(isfield(cfg, "padBefore"), "VoicedSlide だけの項目は入れない");
            base = cfg; base.appOnly = 7;
            f = fullfile(tc.Dir, "p_project.json");
            c2 = cfg; c2.voice = "テスト"; c2.dictFile = fullfile(tc.Dir, "d.csv"); c2.unknown = 1;
            slc.saveProject(f, c2);
            raw = jsondecode(fileread(f, Encoding="UTF-8"));
            tc.verifyEqual(string(raw.dictFile), "d.csv");
            v = slc.loadProject(f, base);
            tc.verifyEqual(v.voice, "テスト");
            tc.verifyEqual(v.appOnly, 7);
            tc.verifyFalse(isfield(v, "unknown"));
            tc.verifyEqual(v.dictFile, string(fullfile(tc.Dir, "d.csv")));
            root = fileparts(fileparts(mfilename("fullpath")));
            ver = regexp(slc.version(), '^\d+\.\d+\.\d+', "match", "once");
            for doc = ["README.md", "CHANGELOG.md"]
                tc.verifyTrue(contains(fileread(fullfile(root, doc), Encoding="UTF-8"), ver), doc + " の版が " + ver + " でない");
            end
        end

        function translations(tc)
            % 英訳の表: 包んだ文がすべて表にあり、%d・%s の数と順が同じ
            root = fileparts(fileparts(mfilename("fullpath")));
            slc.uiLang("en"); c = onCleanup(@() slc.uiLang("ja"));
            tc.verifyEqual(slc.tr("表にない文"), "表にない文");
            L = readlines(fullfile(root, "resources", "i18n_en.csv"), Encoding="UTF-8");
            t = regexp(L(2:end), '^"((?:[^"]|"")*)","((?:[^"]|"")*)"$', "tokens", "once");
            t = t(~cellfun(@isempty, t));
            ja = cellfun(@(x) replace(string(x{1}), '""', '"'), t); en = cellfun(@(x) replace(string(x{2}), '""', '"'), t);
            spec = @(s) string(regexp(s, '%[-+ 0#]*\d*(?:\.\d+)?[dsfgx%]', "match"));
            for i = 1:numel(ja), tc.verifyEqual(spec(en(i)), spec(ja(i)), "書式が違う: " + ja(i)); end
            tc.verifyEqual(slc.tr(ja(1)), en(1));
            missing = strings(0, 1);
            for f = string({dir(fullfile(root, "+slc", "*.m")).name})
                src = readlines(fullfile(root, "+slc", f), Encoding="UTF-8");
                src = join(src(~startsWith(strtrim(src), "%")), newline);
                k = regexp(src, 'slc\.tr\("((?:[^"\n]|"")*)"\)', "tokens");
                for j = 1:numel(k)
                    key = replace(string(k{j}{1}), '""', '"');
                    if any(regexp(key, '[぀-ヿ一-鿿]', "once")) && ~ismember(key, ja), missing(end+1) = key; end %#ok<AGROW>
                end
            end
            tc.verifyEmpty(missing, "英語の表にない文: " + strjoin(missing, " | "));
        end

        function pptxNotes(tc)
            % PowerPoint のノート: 非表示スライドを除き、@click でアニメーションの段階ごとに分ける (PowerPoint は不要)
            root = fileparts(fileparts(mfilename("fullpath")));
            [S, info] = slc.readPptxNotes(fullfile(root, "tests", "data", "sample_slides.pptx"));
            tc.verifyEqual(height(S), 3);                         % 1 枚目 + 2 枚目 (段階 0, 1)。3 枚目は非表示
            tc.verifyEqual(info.slide, [1 2 2]);
            tc.verifyEqual(info.hidden, 3);
            tc.verifySubstring(S.text(1), "[*画像復元]");
            tc.verifySubstring(S.textEn(1), "image restoration");
            tc.verifySubstring(S.text(2), "そのまま割り戻す");
            tc.verifySubstring(S.text(3), "[*ペナルティ]");
            tc.verifyTrue(info.anim(2).expand);
            tc.verifyEqual(info.anim(2).vis, [false true]);       % クリックで登場する図形
            tc.verifyEqual(sum(startsWith(info.script, "# slide ")), 3);   % ページごとの台本 (AnimatedSlide が @ 行を抜き出す)
            tc.verifyTrue(any(contains(info.script, "[*ペナルティ]")));
        end

        function pptxAnimationSteps(tc)
            % 開始・強調・終了の効果と、クリック・直後の区別
            xml = ['<p:timing><p:tnLst><p:par><p:cTn nodeType="mainSeq"><p:childTnLst>' ...
                '<p:cTn id="5" presetID="10" presetClass="entr" presetSubtype="0" nodeType="clickEffect"><p:spTgt spid="3"/></p:cTn>' ...
                '<p:cTn id="6" presetID="10" presetClass="entr" presetSubtype="0" nodeType="withEffect"><p:spTgt spid="4"/></p:cTn>' ...
                '<p:cTn id="7" presetID="8" presetClass="emph" presetSubtype="0" nodeType="clickEffect"><p:spTgt spid="5"/></p:cTn>' ...
                '<p:cTn id="8" presetID="10" presetClass="exit" presetSubtype="0" nodeType="clickEffect"><p:spTgt spid="3"/></p:cTn>' ...
                '</p:childTnLst></p:cTn></p:par></p:tnLst></p:timing>'];
            A = slc.pptxAnimation(xml);
            tc.verifyEqual(A.K, 3);
            tc.verifyEqual(A.spid(:)', [3 4 5]);
            tc.verifyEqual(A.vis, logical([0 1 1 0; 0 1 1 1; 1 1 1 1]));   % 3: 登場→退場, 4: 一緒に登場, 5: 強調だけ
            tc.verifyEqual(slc.pptxAnimation('<p:sld/>').K, 0);
        end

        function pptxToPdfSteps(tc)
            % PowerPoint で PDF に書き出す (アニメーションの段階をページに分ける)。PowerPoint がなければ飛ばす
            try
                winqueryreg("HKEY_CLASSES_ROOT", "PowerPoint.Application\CLSID", "");
            catch
                tc.assumeFail("PowerPoint がありません");
            end
            root = fileparts(fileparts(mfilename("fullpath")));
            f = fullfile(root, "tests", "data", "sample_slides.pptx");
            [~, info] = slc.readPptxNotes(f);
            pdf = slc.pptxToPdf(f, fullfile(tc.Dir, "slides.pdf"), info.anim);
            tc.verifyEqual(pdfinfo(pdf).NumPages, 3);
            [~, t] = system(sprintf('pdftotext "%s" -', pdf));
            pages = split(string(t), char(12));
            tc.verifyFalse(contains(pages(2), "ペナルティ"));      % クリック前は出ていない
            tc.verifyTrue(contains(pages(3), "ペナルティ"));       % クリック後に出る
        end

        function readScriptCsv(tc)
            f = fullfile(tc.Dir, "s.csv");
            writeText(f, ["slide,text,rate"; "1,本日は概要です。,"; ...
                "3,""A, B, C の 3 点です。"",1.2"; "1,続きです。,"; "9,範囲外,"]);
            S = slc.readScript(f, 3);
            tc.verifyClass(S.slide, "double");
            tc.verifyEqual(S.text, ["本日は概要です。 続きです。"; ""; "A, B, C の 3 点です。"]);
            tc.verifyEqual(S.rate(3), 1.2);
            tc.verifyTrue(isnan(S.rate(1)));
            tc.verifyTrue(all(isnan(S.padBefore)));
        end

        function readScriptInfersCount(tc)
            f = fullfile(tc.Dir, "s.csv");
            writeText(f, ["slide,text"; "2,二枚目"]);
            S = slc.readScript(f);
            tc.verifyEqual(height(S), 2);
            tc.verifyEqual(S.text(2), "二枚目");
        end

        function readScriptFolder(tc)
            d = fullfile(tc.Dir, "scripts"); mkdir(d);
            writeText(fullfile(d, "02.txt"), ["一行目"; "二行目"]);
            S = slc.readScript(d, 2);
            tc.verifyEqual(S.text, [""; "一行目二行目"]);   % 日本語どうしは詰めてつなぐ
        end

        function readScriptMarkdown(tc)
            f = fullfile(tc.Dir, "s.md");
            writeText(f, ["<!-- コメント -->"; "前書きは無視"; "# slide 1"; "@rate 1.2"; ...
                "本日は概要です。"; "続きです。"; ""; "## スライド 3 タイトル"; "@padAfter 2"; ...
                "MATLAB"; "を使います。<!-- 行内コメント -->"]);
            S = slc.readScript(f);
            tc.verifyEqual(height(S), 3);
            tc.verifyEqual(S.text, ["本日は概要です。続きです。"; ""; "MATLAB を使います。"]);
            tc.verifyEqual(S.rate(1), 1.2);
            tc.verifyEqual(S.padAfter(3), 2);
            tc.verifyTrue(isnan(S.padAfter(1)));
        end

        function dict(tc)
            f = fullfile(tc.Dir, "d.csv");
            writeText(f, ["from,to"; "AI,エーアイ"; "AIモデル,エーアイモデル"; "MATLAB,マトラボ"]);
            D = slc.readDict(f);
            tc.verifyEqual(height(D), 3);
            tc.verifyEqual(slc.applyDict("AIモデルとAIとMATLAB", D), ...
                "エーアイモデルとエーアイとマトラボ");
            tc.verifyEqual(height(slc.readDict("")), 0);
        end

        function fitImageLetterbox(tc)
            img = 255 * ones(300, 400, 3, "uint8");   % 4:3
            out = slc.fitImage(img, 1920, 1080);
            tc.verifySize(out, [1080 1920 3]);
            tc.verifyEqual(out(540, 100, 1), uint8(0));    % 左右は黒
            tc.verifyEqual(out(540, 960, 1), uint8(255));
        end

        function markers(tc)
            [p, m] = slc.parseMarkers("まず[*劣化モデル]を見ます。[*読み|探す語]と[*0.7,0.55]右の図[*-]。");
            tc.verifyEqual(p, "まず劣化モデルを見ます。読みと右の図。");
            tc.verifyEqual([m.kind], ["word", "word", "xy", "hide"]);
            tc.verifyEqual([m.pos], [3, 13, 16, 19]);
            tc.verifyEqual([m.word], ["劣化モデル", "探す語", "", ""]);
            tc.verifyEqual([m(3).x, m(3).y], [0.7, 0.55]);
            [p, m] = slc.parseMarkers("印なし");
            tc.verifyEqual(p, "印なし"); tc.verifyEmpty(m);
            % 効果音の印 [!名前] (0.12.0): 読まずに位置だけ。名前は英数字・_・- (ほかは印にしない)
            [p, m, snd] = slc.parseMarkers("[!chime]まず[*劣化モデル]を見ます。[!door-1]終わり[!NOTE x]");
            tc.verifyEqual(p, "まず劣化モデルを見ます。終わり[!NOTE x]");
            tc.verifyEqual([m.pos], 3);
            tc.verifyEqual([snd.name], ["chime", "door-1"]);
            tc.verifyEqual([snd.pos], [1, 13]);
            tc.verifyEqual(slc.texToPlain("これは[!chime]\alert{です}"), "これは[!chime]です");   % tex の \narration でもそのまま書ける
            % "…" の中 (AnimatedSlide の指示の値) は日本語どうしの空白を詰めない (0.15.1)
            tc.verifyEqual(slc.texToPlain("@course id=v title=""線形代数 第09回 線形変換"" 次の 行"), ...
                "@course id=v title=""線形代数 第09回 線形変換"" 次の行");
        end

        function ttsTextKeepsMarkPositions(tc)
            D = table("AI", "エーアイ", VariableNames=["from", "to"]);
            [p, m] = slc.parseMarkers("AIで[*AIモデル]を作る");
            [t, pos] = slc.ttsText(p, m, D);
            tc.verifyEqual(t, "エーアイでエーアイモデルを作る");
            tc.verifyEqual(pos, 6);
        end

        function decimalsDigitByDigit(tc)
            % 小数点より後は 1 桁ずつ (40.26 → よんじゅってん に ろく)。0 は「れい」(0.0044 → れいてんれいれいよんよん)。版の番号は変えない。英語の文は変えない
            tc.verifyEqual(slc.readDecimals("PSNR は 40.26 dB、0.5 秒"), "PSNR は 40点ニロク dB、レイテンゴ 秒");
            tc.verifyEqual(slc.readDecimals("円周率 ３．１４"), "円周率 ３点イチヨン");
            tc.verifyEqual(slc.readDecimals("版 0.31.5 と 192.168.0.1"), "版 0.31.5 と 192.168.0.1");
            tc.verifyEqual(slc.readDecimals("1.09。"), "1点レイキュウ。");
            tc.verifyEqual(slc.readDecimals("0.0044"), "レイテンレイレイヨンヨン");
            tc.verifyEqual(slc.readDecimals("25.64デシベル、0.073"), "25点ロクヨンデシベル、レイテンレイナナサン");   % カタカナ (ひらがなの「ろくよん」は「ろくじゅうよん」と読まれた。0.18.0)
            [t, pos] = slc.ttsText("値は40.26で図", struct(pos={9}), slc.readDict(""));   % 印 (図) の位置も移る
            tc.verifyEqual(t, "あたいは40点ニロクで図");   % 「値」は「あたい」(slc.readCounters)
            tc.verifyEqual(pos, 12);
            tc.verifyEqual(slc.ttsText("PSNR is 40.26 dB", struct(pos={}), slc.readDict("")), "PSNR is 40.26 dB");
        end

        function countersAndAtai(tc)
            % 「1 つ」〜「9 つ」は ひとつ…ここのつ、数字と 年・回・個・歩・か所 の間の空白を取る、単独の「値」は あたい (読み上げ用の文だけ)
            tc.verifyEqual(slc.readCounters("1 つ、2つ、3 つの値、9 つめ"), "ひとつ、ふたつ、みっつのあたい、ここのつめ");
            tc.verifyEqual(slc.readCounters("10 つ、1.5 つ、13 問すべて、2 分の 1"), "10 つ、1.5 つ、13 問すべて、2 分の 1", "2 桁・小数・ほかの語は変えない");
            tc.verifyEqual(slc.readCounters("2026 年に 1 回、9 個を 1 歩、3 か所"), "2026年に 1回、9個を 1歩、3か所");
            tc.verifyEqual(slc.readCounters("絶対値を取る。近傍の値から、小さい値、同じ値)、値の分布"), ...
                "ぜったいちを取る。近傍のあたいから、小さいあたい、同じあたい)、あたいの分布");
            tc.verifyEqual(slc.readCounters("画素値・平均値・固有値、値段、しきい値、外れ値、ピーク値、RGB値"), ...
                "画素値・平均値・固有値、値段、しきい値、外れ値、ピーク値、RGB値", "「ち」「ね」と読む語は変えない");
            D = table("値", "ね", VariableNames=["from", "to"]);
            tc.verifyEqual(slc.ttsText("この値は 1 つ", struct(pos={}), D), "このねは ひとつ", "辞書が先 (別の読みにしたい語は辞書で)");
            [t, pos] = slc.ttsText("3 つの値を図に", struct(pos={7}), slc.readDict(""));   % 印 (図) の位置も移る
            tc.verifyEqual(t, "みっつのあたいを図に"); tc.verifyEqual(pos, 9);
            tc.verifyEqual(slc.ttsText("The value is 1 of 3", struct(pos={}), slc.readDict("")), "The value is 1 of 3");
        end

        function englishWordsInKana(tc)
            % 日本語の文の英単語をカタカナで読む (e2k が入っているときだけ)。略語は綴りどおり。辞書が先。英語の文は変えない
            tc.assumeTrue(slc.findE2k() ~= "", "e2k が入っていない");
            tc.verifyEqual(slc.englishKana("リポジトリを clone して GitHub に push。PSNR と tmux"), ...
                "リポジトリを クローン して ギットハブ に プッシュ。PSNR と tmux");
            D = table("Python", "パイソン", VariableNames=["from", "to"]);
            [t, pos] = slc.ttsText("Python で clone する", struct(pos={16}), D);   % 印は「する」
            tc.verifyEqual(t, "パイソン で クローン する");
            tc.verifyEqual(pos, 13);
            tc.verifyEqual(slc.ttsText("Please clone it", struct(pos={}), D), "Please clone it");
        end

        function markTimes(tc)
            w = [1 0.1; 4 0.5; 9 1.2];
            tc.verifyEqual(slc.markTime(4, w, 12, 2), 0.5);
            tc.verifyEqual(slc.markTime(5, w, 12, 2), 1.2);
            tc.verifyEqual(slc.markTime(13, w, 12, 2), 2);       % 末尾 → 発話の終わり
            tc.verifyEqual(slc.markTime(7, zeros(0, 2), 12, 2), 1);   % 時刻なし → 文字数比
        end

        function subtitleSplit(tc)
            t = "本日は概要です。まず市場！次に、競合、そして価格です";
            [p, pos] = slc.splitSubtitle(t, 8);
            tc.verifyEqual(p, ["本日は概要です"; "まず市場！"; "次に、競合、"; "そして価格です"]);
            tc.verifyEqual(pos, [1; 9; 14; 20]);
            tc.verifyEqual(extractBetween(repmat(t, size(p)), pos, pos + strlength(p) - 1), p);   % 位置は元の文の中
            tc.verifyEqual(slc.splitSubtitle("あいうえおかきくけこさしす", 5), ["あいうえお"; "かきくけこ"; "さしす"]);
            tc.verifyEmpty(slc.splitSubtitle("", 10));
            [p, pos] = slc.splitSubtitle("これは AnimatedSlide のデモです", 20);       % 文の中の英単語は切らない
            tc.verifyEqual(p, ["これは AnimatedSlide"; "のデモです"]);
            tc.verifyEqual(pos, [1; 19]);
            tc.verifyEqual(slc.splitSubtitle("あいうえおABCDEFGHかきく", 8), ["あいうえお"; "ABCDEFGH"; "かきく"]);
            tc.verifyEqual(slc.splitSubtitle("これは AnimatedSlide のデモです", 12), ["これは"; "AnimatedSlide"; "のデモです"]);   % 上限より長い英単語も切らない
            e = "First sentence here. Second one, which is rather long and keeps going on.";
            [p, pos] = slc.splitSubtitle(e, 30, "en");
            tc.verifyEqual(p, ["First sentence here."; "Second one,"; "which is rather long and keeps"; "going on."]);
            tc.verifyEqual(extractBetween(repmat(e, size(p)), pos, pos + strlength(p) - 1), p);
        end

        function findKeywordInWords(tc)
            W = table(["ヘッダー語"; "本文の"; "ヘッダー語"; "JPEG"; "2000"], [0.4; 0.1; 0.1; 0.1; 0.3], ...
                [0.01; 0.3; 0.5; 0.7; 0.7], [0.5; 0.2; 0.3; 0.25; 0.4], [0.03; 0.35; 0.55; 0.75; 0.75], ...
                [1; 2; 2; 3; 3], VariableNames=["text", "x0", "y0", "x1", "y1", "line"]);
            [pt, box] = slc.findKeyword(W, "ヘッダー語", 1);         % 行 1 は避ける
            tc.verifyEqual(box(2), 0.5);
            tc.verifyEqual(pt(1), 0.2, AbsTol=1e-12);
            [~, box] = slc.findKeyword(W, "ｊｐｅｇ ２０００");      % 全角・空白を無視
            tc.verifyEqual(box([1 3]), [0.1 0.4]);
            [pt, ~, sc] = slc.findKeyword(W, "へッダー語", 1);       % あいまい一致 (OCR の誤り)
            tc.verifyFalse(isnan(pt(1)));
            tc.verifyGreaterThan(sc, 0);
            tc.verifyTrue(all(isnan(slc.findKeyword(W, "存在しない語"))));
        end

        function autoMarkerInsertion(tc)
            body = ["ウェーブレット変換"; "画像復元の概要"; "まとめ"; "JPEG2000はブロックノイズが目立たない"];
            t = slc.autoMarkers("まずウェーブレット変換を復習し、次に画像復元の概要を説明します。最後にまとめです。", body);
            tc.verifyEqual(t, "まず[*ウェーブレット変換]を復習し、次に[*画像復元の概要]を説明します。最後に[*まとめ]です。");
            t = slc.autoMarkers("JPEG2000はノイズが少ない。すでに[*JPEG]指定済み。", body);
            tc.verifyEqual(t, "[*JPEG2000]はノイズが少ない。すでに[*JPEG]指定済み。");
        end

        function joinWordsSpacing(tc)
            tc.verifyEqual(slc.joinWords(["JPEG", "と", "JPEG2000", "kB"]), "JPEGとJPEG2000 kB");
        end

        function pointerCsv(tc)
            f = fullfile(tc.Dir, "p.csv");
            writeText(f, ["slide,time,x,y,keyword,duration"; "1,0.5,0.2,0.3,,"; "2,1.0,,,PSNR,3"; "2,4,,,,"]);
            P = slc.readPointerCsv(f);
            tc.verifyEqual(P.slide', [1 2 2]);
            tc.verifyEqual(P.keyword', ["", "PSNR", ""]);
            tc.verifyEqual(P.duration(2), 3);
            tc.verifyTrue(isnan(P.x(3)));
        end

        function contentBoxMatchesFit(tc)
            cb = slc.contentBox(400, 300, 1920, 1080);
            tc.verifyEqual(cb, [240 0 1440 1080]);
        end

        function dictLanguage(tc)
            f = fullfile(tc.Dir, "d.csv");
            writeText(f, ["from,to,lang"; "MATLAB,マトラボ,"; "SNR,S N R,en"]);
            D = slc.readDict(f);
            tc.verifyEqual(D.lang, ["ja"; "en"]);
            D2 = slc.readDict(fullfile(tc.Dir, "none.csv"));
            tc.verifyEqual(D2.Properties.VariableNames, {'from', 'to', 'lang'});
        end

        function narrationFromTex(tc)
            txt = join(["# VoicedSlide narration v1"; ...
                "N" + char(9) + "1" + char(9) + "ja" + char(9) + "これが\alert {逆問題}です。50\% の雑音"; ...
                "N" + char(9) + "1" + char(9) + "ja" + char(9) + "続きです。"; ...
                "N" + char(9) + "1" + char(9) + "en" + char(9) + "First."; ...
                "N" + char(9) + "1" + char(9) + "en" + char(9) + "Second."; ...
                "P" + char(9) + "2" + char(9) + "fig" + char(9) + "0.25" + char(9) + "0.5"; ...
                "N" + char(9) + "9" + char(9) + "ja" + char(9) + "範囲外"], newline);
            [S, A] = slc.parseNarration(txt, 2);
            tc.verifyEqual(S.text, ["これが逆問題です。50% の雑音続きです。"; ""]);
            tc.verifyEqual(S.textEn(1), "First. Second.");
            tc.verifyEqual(A.name, "fig");
            tc.verifyEqual([A.page A.x A.y], [2 0.25 0.5]);
            [p, m] = slc.parseMarkers("次に[*@fig]この図です。");
            tc.verifyEqual(p, "次にこの図です。");
            tc.verifyEqual(m.kind, "anchor");
            tc.verifyEqual(m.word, "fig");
            [p, m] = slc.parseMarkers("[*@char|@char]で位置");                  % | があれば @ で始まっても語 (0.4.1)
            tc.verifyEqual(p, "@charで位置");
            tc.verifyEqual([m.kind m.word], ["word" "@char"]);
            tc.verifyEqual(slc.anchorPoint(struct(anchors=A), 1, "fig"), [0.25 0.5]);   % 別のページでも名前で探す
            tc.verifyTrue(all(isnan(slc.anchorPoint(struct(anchors=A), 1, "none"))));
        end

        function narrationOtherLanguages(tc)
            % ja / en 以外の言語の行 (AnimatedSlide の "asl" の @ 行) はセリフにせず extra に (0.2.0。前は日本語のセリフとして読んでいた)
            tb = char(9);
            txt = join(["N" + tb + "1" + tb + "ja" + tb + "一枚目です。"; ...
                "N" + tb + "1" + tb + "asl" + tb + "@char msip right"; ...
                "N" + tb + "1" + tb + "asl" + tb + "@cue mark:1 act=point"; ...
                "N" + tb + "2" + tb + "asl" + tb + "@say こんにちは"; ...
                "N" + tb + "2" + tb + "en" + tb + "Two."], newline);
            [S, ~, X] = slc.parseNarration(txt, 2);
            tc.verifyEqual(S.text, ["一枚目です。"; ""]);
            tc.verifyEqual(S.textEn(2), "Two.");
            tc.verifyEqual(X.page', [1 1 2]);
            tc.verifyEqual(X.order', [1 2 1]);
            tc.verifyEqual(X.lang', ["asl" "asl" "asl"]);
            tc.verifyEqual(X.text(2), "@cue mark:1 act=point");
        end

        function parallelJobs(tc)
            % 背景のスレッドで並べて走らせる (音声合成の先に作っておく。0.14.0)
            files = tc.Dir + filesep + "j" + (1:5) + ".txt";
            jobs = arrayfun(@(i) {"job " + i, files(i)}, 1:5, UniformOutput=false);
            n = 0;
            ok = slc.runParallel(@writelines, jobs, MaxJobs=3, Progress=@(d, m) count(d, m));
            tc.verifyEqual(ok, true(1, 5));
            tc.verifyTrue(all(arrayfun(@isfile, files)));
            tc.verifyEqual(strtrim(string(fileread(files(4)))), "job 4");
            tc.verifyGreaterThan(n, 0);
            ok = slc.runParallel(@writelines, {{"x", tc.Dir + "/one.txt"}, {"y", tc.Dir + "/two.txt"}}, MaxJobs=1);
            tc.verifyEqual(ok, false(1, 2));                  % 1 つずつなら何もしない (呼ぶ側の処理に任せる)
            tc.verifyFalse(isfile(tc.Dir + "/one.txt"));
            ok = slc.runParallel(@error, {{"a:b", "わざと"}, {"a:b", "わざと"}}, MaxJobs=2);
            tc.verifyEqual(ok, false(1, 2));                  % 失敗しても止まらない
            tc.verifyEqual(slc.ttsJobs(struct(ttsEngine="windows")), 1);   % MATLAB の中の .NET は並べない
            tc.verifyEqual(slc.ttsJobs(struct(ttsEngine="sovits")), 1);
            tc.verifyGreaterThanOrEqual(slc.ttsJobs(struct(ttsEngine="pyopenjtalk")), 1);
            tc.verifyLessThanOrEqual(slc.ttsJobs(struct(ttsEngine="pyopenjtalk")), 6);
            function count(d, m), n = n + 1; tc.verifyLessThanOrEqual(d, m); end
        end

        function startCoverAndGuard(tc)
            % 起動中の板 (startCover / endCover) と、押した直後の知らせ・二度押しの防ぎ (guardButtons)
            f = uifigure(Position=[100 100 480 300]);
            tc.addTeardown(@() delete(f));
            cover = slc.startCover(f, App="Test");
            g = uigridlayout(f, [3 1], Visible="off");
            n = struct(a=0, b=0, c=0);
            b2 = uibutton(g, Text="B", ButtonPushedFcn=@(~, ~) count("b"));
            b1 = uibutton(g, Text="A", ButtonPushedFcn=@(~, ~) inA());
            b3 = uibutton(g, Text="C", ButtonPushedFcn=@(~, ~) count("c"));
            tc.verifyEqual(string(g.Visible), "off");
            slc.endCover(cover);
            tc.verifyEqual(string(g.Visible), "on");
            tc.verifyFalse(isvalid(cover));
            slc.guardButtons(f, Exclude=b3);
            b1.ButtonPushedFcn(b1, []);                   % A の処理の中で B が押されても B は動かない
            tc.verifyEqual([n.a n.b], [1 0]);
            t = findall(f, Tag="slcBusyToast");
            tc.verifyNumElements(t, 1);
            tc.verifyEqual(string(t.Visible), "off");     % 終わったら消える
            tc.verifyEqual(string(f.Pointer), "arrow");
            b2.ButtonPushedFcn(b2, []);                   % 終わった後は動く
            tc.verifyEqual(n.b, 1);
            tc.verifyEqual(string(b3.BusyAction), "queue");   % 除いたボタンは包まない
            b3.ButtonPushedFcn(b3, []);
            tc.verifyEqual(n.c, 1);
            function inA()
                n.a = n.a + 1;
                tc.verifyEqual(string(t1().Visible), "on");     % 押した直後に出ている
                b2.ButtonPushedFcn(b2, []);
            end
            function count(k), n.(k) = n.(k) + 1; end
            function t = t1(), t = findall(f, Tag="slcBusyToast"); end
        end

        function marksWithoutTimes(tc)
            % 時刻なしで印の位置だけ (AnimatedSlide のライブ発表): t は呼ぶ側が決めた値 (印の順番) のまま、t の順に並ぶ
            A = table(1, "fig", 0.25, 0.5, VariableNames=["page", "name", "x", "y"]);
            ctx = struct(anchors=A);
            cfg = slc.defaultConfig();
            [~, m] = slc.parseMarkers("[*0.5,0.4]次に[*@fig]図、[*-]消す、[*@none]");
            for i = 1:numel(m), m(i).t = i; end
            [ev, msgs] = slc.locateMarks(ctx, 1, m, cfg);
            tc.verifyEqual([ev.t], [1 2 3]);
            tc.verifyEqual([ev.kind], ["xy" "xy" "hide"]);
            tc.verifyEqual([ev(2).x ev(2).y], [0.25 0.5]);
            tc.verifyEqual(ev(2).label, "@fig");
            tc.verifyEqual(ev(1).box, [0.47 0.37 0.53 0.43], AbsTol=1e-12);   % 座標指定は点のまわりの小さな正方形
            tc.verifyNumElements(msgs, 1);                                    % 無い \pointhere は入れずに知らせる
            tc.verifyTrue(contains(msgs, "none"));
            % resolvePointers (動画) も同じ結果 (t は秒)
            clips = struct(marks=m, dur=100, start=0);
            c = cfg; c.pointerMode = "semi";
            clips = slc.resolvePointers(clips, ctx, c);
            tc.verifyEqual([clips.pointer.x], [ev.x]);
        end
    end
end

function writeText(f, lines)
fid = fopen(f, "w", "n", "UTF-8");
fprintf(fid, "%s\n", lines);
fclose(fid);
end

function writeBytes(f, b)
fid = fopen(f, "w"); fwrite(fid, b); fclose(fid);
end

function b = readBytes(f)
fid = fopen(f, "r"); b = fread(fid, Inf, "*uint8")'; fclose(fid);
end
