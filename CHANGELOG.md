# 変更履歴

## 1.0.0 (2026-12-06)

GitHub で公開する最初の版。0.19.0 からのコードの違いは、ファイルの署名（`slc.signFile` など）と起動画面の絵（`slc.splashImage`）。

- README の「使い方」を 3 つのアプリに合わせて書き直した（GitHub から取り出す手順、起動のしかた、SlideCore を探す順。各アプリの Releases のツールボックスには SlideCore が同梱される）
- `ADDONS.md` をコードに合わせて補った（`description` の欄、`slc.removeAddon` と窓の［外す］の違い、`slc.importAddon` の `Replace`、環境変数の働き）
- LICENSE の AGPL の例外を、このリポジトリにある `tools/sbv2_tts.py` だけにした
- `tools/sovits_tts.py`・`tools/openjtalk_tts.py` に SPDX の行（MIT）を足した
- `slc.newAddon` が作る README のボタンの名前を画面に合わせた
- `slc.splashImage`: 起動画面の絵を正方形（400×400）で描くようにした（MATLAB Compiler が絵を 400×400 に引き伸ばして組み込むので、横長の絵は縦に伸びて見えた）
- README に「公式の配布元」を足した（配布元は GitHub のリポジトリだけ、タグの署名、名前の使い方、偽の配布物の知らせ先）
- **書き出したファイルの署名**（なりすましへの備え）: `slc.signKeys`（作者の鍵の組を作る。ECDSA P-256、秘密鍵は合言葉で包める）・`slc.signFile`（ファイルの横に `<名前>.slcsig` を作る。元のファイルは変えない）・`slc.verifyFile`（確かめる。鍵の指紋も比べられる）。`resources/slc-sign.html` は、受け取った人がブラウザで開いて確かめる 1 枚のページ（ファイルと `.slcsig` を落とす。ネットワークには何も送らない。`?key=<指紋>` で指紋を入れた形で開ける）。MATLAB からは同じページを見えない uihtml で動かす。守れるのは「その鍵の持ち主が書き出したもので、書き換えられていない」こと。本人の鍵かどうかは、公式の場所に載せた指紋と比べて確かめる
- **署名の窓と設定**: `slc.signWindow`（3 つのアプリの［署名…］。鍵を作る・選ぶ・指紋・公開鍵と確かめるページの書き出し・ファイルに署名・確かめる）、`slc.signSetting`（書き出しに署名を付けるかどうかと鍵。この PC の設定で、3 つのアプリで共通）、`slc.signOutputs`（アプリが書き出しの最後に呼ぶ。書き出しは止めない）、`slc.userKeysDir`（鍵の置き場所）
- 署名の窓の行の数を直した（知らせの欄が狭く、ボタンの列の下に空きができていた）。合言葉の窓のボタンの字を 1 行に保つ
- README を整えた（関数の一覧と SlideCore の入り方を表にし、長い段落を短い項目に分けた）
- ヘルプ・アシスト（`slc.helpWindow`）: 単独アプリ（MATLAB Runtime）では保管庫（`setSecret`）が使えないので、ボタンを［キーの入れ方…］にし、環境変数での入れ方（Windows では `setx`）と、今入っているかを出すようにした。保管庫の関数は `feval` で呼び、単独アプリの組み立てで警告が出ないようにした（`slc.helpAsk` も単独アプリでは環境変数だけを見る）
- ヘルプ・アシスト: 近い節の一覧は節の名前だけにした（章の名前まで出すと後ろが切れた。同じ名前が並ぶときだけ章の名前も）。節の本文の 1 行目に章の名前を出す
- `slc.helpPlain`: マニュアルの Markdown の表を、見出しを付けた 1 行ずつ（・生成 — 地図: … / 要るもの: …）に直す。「検索だけ」の答えと節の本文に使う（AI に渡す文は表のまま）
- 日本語のセリフの「1 つ」「2026 年」「値」を、読み上げで正しく読むようにした（`slc.readCounters`。`slc.ttsText` が辞書の後に、かな・漢字を含む文にだけ使う。字幕・スライドの字は変えない）。台本は数字と助数詞の間に半角の空白を入れて書くが、Open JTalk は空白があると「1 つ」を「いちつ」、「1 回」を「いちかい」、「2026 年に」を「…ろくとしに」と読み、単独の「値」を「ね」と読むことが多かった。「1 つ」〜「9 つ」は「ひとつ」〜「ここのつ」に、数字と「年・回・個・歩・か所」の間の空白は取り、「絶対値」は「ぜったいち」に、両どなりが漢字でない「値」は「あたい」にする（「しきい値」「外れ値」「ピーク値」などは変えない）。別の読みにしたい語は、読み替えの辞書に書けば先に置き換わる。テスト `countersAndAtai`

## 0.19.0 (2026-12-06)

- **アドオン**: キャラクター・プラグイン・TeX のテーマ・設定の値をアプリに足すフォルダ（目印は `slideaddon.json`）。VoicedSlide・AnimatedSlide・RefactoredSlide で共通に使い、だれでも作れる。作り方は [ADDONS.md](ADDONS.md)
  - `slc.addons`（一覧。使うアプリ `apps`・要る SlideCore の版 `minCore` で絞る）、`slc.addAddon`・`slc.removeAddon`・`slc.addonPaths`（登録。MATLAB の設定に覚え、3 つのアプリで共通）、`slc.importAddon`（zip を `slc.userAddonsDir()` に展開）、`slc.newAddon`（ひな形）
  - アプリが中身を引く `slc.addonDirs`（`characters`・`plugins`・`latex`）と `slc.addonSetting`（`settings.json` の値）
  - 窓 `slc.addonWindow`（一覧・追加・取り込み・外す・ひな形を作る）。各アプリの［アドオン…］から開く
  - `slc.compileTex` は、アドオンの `latex/` も TeX の検索先に足す
- `tools/checkPublic`: 公開のリポジトリに入れてはいけないもの（CLAUDE.md・似顔絵・学習用の声の書き出し・MATLAB Drive の共有リンク・配る共有フォルダや連絡用のフォルダの名前。`.aslpres` の中も）が、git に入るファイルに無いかを調べる。コミットの前に使う
- README の公開の書き方を、4 つのリポジトリを公開する形にそろえた（冒頭に 3 つのアプリへのリンク）
- テスト `addonsRegisterAndUse`・`addonWindowLists`（利用者の登録と取り込み先は使わない）・`checkPublicFindsPrivate`

## 0.18.1 (2026-12-05)

- **GitHub で公開する準備**（AnimatedSlide 0.46.1 と同時）。README の「今は非公開」を公開の形に、clone の手順を HTTPS にし、MATLAB Drive の共有リンクを外した。コードは変えていない

## 0.18.0 (2026-11-06)

- `slc.readDecimals`: 小数点より後の数字を**カタカナ**で書くようにした（「25.64」→「25点ロクヨン」、「0.073」→「レイテンレイナナサン」）。前のひらがなの「ろくよん」は、Style-Bert-VITS2 (Open JTalk) が続けて 1 つの数として「ろくじゅうよん」と読み、「れいななさん」も「れいななじゅうさん」になっていた。カタカナの「ロクヨン」なら 1 桁ずつ読むことを、Style-Bert-VITS2 の g2p で確かめた。テスト `decimalsDigitByDigit` に 1 件追加
- 確かめたこと: Linux で tSlc 38 件（PowerPoint の 1 件は前提で飛ばす）

## 0.17.0 (2026-10-30)

- `slc.listVoices(engine)` を VoicedSlide の `vs.listVoices` から移した (Windows 標準 (System.Speech)・WinRT の声の一覧 = table (name, gender, language)、日本語が先。WinRT は覚えておく)。AnimatedSlide 0.34.0 の設定で、メイン・サブの声の名前を一覧から選べるように。VoicedSlide はまだ `vs.listVoices` を使う (同じ中身)。テスト `listVoicesTable`

## 0.16.1 (2026-10-30)

- `latex/s2vnarration.sty`: 環境変数 `S2V_DROP_NARRATION=1` のときは `<jobname>.s2v` を書かず、PDF にセリフを添付しない (AnimatedSlide 0.33.0 で、TeX のセリフを台本 (.md) に移して編集したとき、VoicedSlide 用の PDF に古い TeX のセリフが残らないように。ふだんの組版は変わらない)

## 0.16.0 (2026-10-29)

- **PowerPoint の入力を VoicedSlide から移した** (`slc.readPptxNotes`・`slc.pptxAnimation`・`slc.pptxToPdf`。AnimatedSlide でも pptx を開けるように): ノートがセリフ (`[*語]`・`@en`・`@rate`、`@click` でアニメーションの段階ごとのページ)、PowerPoint (Windows) で段階ごとのページの PDF に書き出す。エラーの ID は `slc:noPowerPoint` (Windows 以外では、PowerPoint を探さずに「書き出せるのは Windows だけ」と知らせる)
- `slc.readPptxNotes` の `info.script`: PDF のページごとに `# slide N` を付けた台本の行 (AnimatedSlide がノートの `@char`・`@quiz` などの @ 行を抜き出す)
- テスト `pptxNotes`・`pptxAnimationSteps`・`pptxToPdfSteps` (VoicedSlide から。見本は `tests/data/sample_slides.pptx`)

## 0.15.1 (2026-10-29)

- `slc.texToPlain` は `"…"` の中の日本語どうしの空白を詰めない。tex の `\asldirective{course title="線形代数 第09回 線形変換処理"}` の題名が「線形代数第09回線形変換処理」と詰まって修了証に出ていた。セリフの中の tex の改行は今までどおり詰める
- 小数の 0 は「れい」と読む (`slc.readDecimals`。整数の部分が 0 だけのときも「れいてん」。「0.0044」は「れいてんれいれいよんよん」)。前は「0点ぜろぜろよんよん」
- テスト `markers` に 1 件、`decimalsDigitByDigit` に 1 件

## 0.15.0 (2026-10-29)

- **日本語のセリフの英単語をカタカナの読みに** (`slc.englishKana`・`slc.findE2k`・`tools/e2k_kana.py`): 日本語の声は辞書に無い英単語を 1 文字ずつ読んでいた (clone → シーエルオーエヌイー)。外のツール **e2k** (英語 → カタカナの小さなモデル。CPU。コードは Unlicense、モデルは Wiktionary・JMdict/EDICT (CC BY-SA) と CMUDict (BSD) から学習) を `~/.local/share/slc/e2k/python` (Windows は `%LOCALAPPDATA%\slc\e2k\python`) に入れておくと、`slc.ttsText` が辞書の後にカタカナにする (clone → クローン、GitHub → ギットハブ)。すべて大文字 (PSNR)・1 文字・e2k の NGram が英単語らしくないと判じた語 (tmux・mkdir)・略語を含む語 (iOS) は綴りどおり。辞書が先に効くので、外れた読み (Python → ピソン) は辞書で直す。英語の文には使わない。e2k が無ければ今までどおり。読みは起動中だけ覚え、Python は 1 文に 1 回
- `slc.ttsText` は区間をまとめて読み替える (英単語の Python を 1 回で済ませる)
- テスト `englishWordsInKana` (e2k が無ければ飛ばす)

## 0.14.2 (2026-10-29)

- 日本語のセリフの小数を、小数点より後は 1 桁ずつ読む (`slc.readDecimals`。`slc.ttsText` が辞書の後に、かな・漢字を含む文にだけ使う)。「40.26」は「よんじゅってん に ろく」。Style-Bert-VITS2 は「40.26」を「四十点二六」に直して「ヨンジュッテンニジュウロク」と読んでいた (3.14 は「サンテンジュウヨン」)。小数点より後を「40点にろく」とかなで書く (Open JTalk も同じに読む)。版の番号・IP アドレス (点が 2 つ以上) と英語の文は変えない。全角 (４０．２６) も同じ
- テスト `decimalsDigitByDigit`

## 0.14.1 (2026-10-28)

- `slc.askPassphrase`: 合言葉の窓が画面からはみ出て入力しにくかった。窓の高さを中身に合わせ (ページが中身の高さを知らせる。前は 300 px の固定で、説明が 3 行・欄が 2 つの書き出しでは、文字の大きさの設定や英語で欄やボタンが切れた)、元の窓のある画面 (MonitorPositions) の中に収める (元の窓が画面からはみ出ていても)

## 0.14.0 (2026-10-27)

次の点に対応した: 起動に時間がかかり窓がなかなか出ない / ボタンを押した後の反応が遅いと、押されたか分からず何度も押してしまう / 処理そのものの高速化 (並列化など)。

- `slc.startCover` / `slc.endCover`: アプリの窓を作った直後に「〈アプリ〉を起動しています… 初めての起動は 1 分ほどかかることがあります」の板を出し、画面の部品を見えないまま作ってから見せて消す (uifigure はあとから作った部品が上に重なるので、板を先に作る)
- `slc.guardButtons(窓か入れ物, Exclude=, ExcludeFcn=)`: ボタンを押した直後に窓の上の真ん中に「⏳ お待ちください…」を出し、マウスを待ちの形に。処理の間に押された同じ窓のボタンは何もしない (終わったら、たまったクリックを印が立っているうちに流して捨てる)。包んだボタンは包み直さない (あとから作ったタブに使える)
- `slc.splashImage`: 単独アプリ (Windows) の起動画面の画像 (MATLAB Runtime が立ち上がるまで。日本語と英語)
- `slc.runParallel(fn, jobs, MaxJobs=, Progress=)`: 同じ関数を MATLAB の背景のスレッド (backgroundPool) で並べて走らせる。音声合成の「足りないキャッシュを先に並べて作る」に使う (失敗したものは呼ぶ側の 1 行ずつの処理がもう一度作り、そこで知らせる)。`slc.ttsJobs(cfg)`: 並べてよい数 (pyopenjtalk・command・winrt はコアの半分まで最大 6、kokoro は 2、Windows 標準 (MATLAB の中の .NET。背景のスレッドでは使えない)・sovits・sbv2・クラウドは 1 = 並べない)。Windows の ARM の上の x64 の MATLAB で、pyopenjtalk の長めの 9 文が 40 → 22 秒
- テスト `startCoverAndGuard`・`parallelJobs`。`pyopenjtalkLongSentence` は Windows で Python の出力が Shift_JIS になり落ちていたので `-X utf8` に

## 0.13.1 (2026-10-27)

- `split_long` が複合の助詞の途中で切っていた (「内容に、ついて」。Windows の pyopenjtalk-plus で見つかった): 次の句が「ついて」「対して」「よって」「従って」「関して」などで始まる所では切らない (「内容について、わからないところや…」)。キャッシュの条件 `ojtSplit` を 2 にして作り直す。テスト `pyopenjtalkLongSentence` (M001 の長い文が 8 秒未満・「について」を分けない)。Windows でも pyopenjtalk-plus で 13.4 → 6.5 秒などと効くことを確かめた

## 0.13.0 (2026-10-27)

- **Open JTalk の男性の声 (M001) で、長い文の終わりが何秒も伸びていたのを直した**: 「書きます」「進められます」などの文末や質問の手前で急に読み方が遅くなっていた。読点のない息継ぎの区切りが約 30 モーラを超えると、HTS の声が文末の音を伸ばす (「…を並行して進められます。」37 モーラで 11.9 秒のうち文末だけで約 7 秒。29 モーラまでは正常。女性の声 Mei では起きない)。`tools/openjtalk_tts.py` の `split_long` が、26 モーラを超える区切りを、アクセント句の境目で真ん中に近い所 (助詞・て・ば の後を優先し、「の」の後では切らない) に「、」を入れて分ける。11.9 → 5.9 秒、10.0 → 7.0 秒。前の音声を使い回さないよう、`slc.speechAudio` のキャッシュの条件に `ojtSplit` を足した

## 0.12.0 (2026-10-24)

- **台本の効果音の印 `[!名前]`** (VoicedSlide 1.11.0): `slc.parseMarkers` が `[!名前]` (名前は英数字・_・-) を取り除き、3 つ目の出力 `sounds` (pos = 読み上げる文の位置, name) で返す。読み上げ・字幕・AnimatedSlide の台本からも消える (2 つしか出力を受け取らない所は今までどおり)。`[!NOTE x]` のように空白などのあるものは印にしない。tex の `\narration{…}` にもそのまま書ける (`slc.texToPlain` は触らない)
- **登録した効果音**: `slc.soundNames(dir)` が内蔵の chime・click・pop と、フォルダの音声ファイル (WAV・MP3・M4A・AIFF・FLAC・OGG。拡張子を除いた名前が英数字・_・- のもの。内蔵と同じ名前は使わない) の名前とパスを返す。`slc.soundEffect(name, fs, Dir=, Ffmpeg=)` が名前で探し、無ければ `slc:soundName`
- `slc.mixAudio` の `Offset`・`Total`: 全体の一部だけを混ぜる (VoicedSlide の 1 枚の試聴。BGM を動画の同じ所から、フェードは全体の始めと終わりだけ。`Total=Inf` で終わりのフェードなし)
- テスト `markers`・`mixBgmAndEffects` に足した

## 0.11.0 (2026-10-24)

- **BGM と効果音を重ねる部品** (VoicedSlide 1.10.0 の BGM・効果音。AnimatedSlide でも使える): `slc.mixAudio(voice, fs, Bgm=, Speech=, Effects=)` が声に BGM と効果音を重ね、重ねた BGM と効果音だけのトラックも返す (Premiere 用に別のファイルにするため)。BGM は鳴っている所の RMS を `BgmLevel` (既定 -32 dBFS) にそろえ、全体より短ければつなぎ目を等パワーでクロスフェードして繰り返し (`BgmLoop`)、始めと終わりを `BgmFade` 秒でフェード、話している区間と効果音の間は `BgmDuck` dB 下げる (0.15 秒前から、0.5 秒後まで、0.3 秒かけて)。効果音はピークを `EffectLevel` (既定 -18 dBFS) にそろえる。全体のピークが 0.99 を超えたら全体を下げる
- `slc.soundEffect(name, fs)`: 内蔵の効果音 chime (2 音のチャイム)・click・pop をその場で合成する (配ってよい音。乱数は固定)。名前が内蔵の音でなければファイルとして読む
- `slc.readAudio(file, fs, ffmpeg)`: 音声ファイルを fs のモノラルで読む (audioread → だめなら ffmpeg)
- テスト `mixBgmAndEffects`

## 0.10.2 (2026-10-24)

- **ヘルプ・アシストが AI に渡すのは、質問に近い段落だけに** (Windows で PC の中の Ollama (gemma3:4b) に「吹き込んだ自分の声で代理モードを読ませるには？」と聞くと、近い節 4 つ (8,485 字) を渡して 105 秒かかり、正しい段落 (［代理モードの声］=「吹き込み」) が中にあるのに、関係の無い相棒・クイズの設定を答えた): 新しい `slc.helpPassages` が、近い節を段落・箇条書きの 1 項目 (続きの行も)・表の 1 行 (見出しの行付き) に分け、`slc.helpSearch` と同じ点の付け方で近い順に 3 個まで・合わせて 2,400 字まで選ぶ (点の付かない段落は入れない)。同じ質問で 1,195 字・42 秒になり、正しく「［代理モードの声］を「吹き込み」に」と答えた
- **答えの下に、AI に渡した段落をそのまま出す** (`slc.helpWindow`。答えと食い違うときは段落のほうが正しい、と添える)。「検索だけ」も、節の見出しではなく近い段落を出す。下の一覧 (近い節。選ぶと節の本文) は今までどおり
- テスト `helpAssistant` に段落の分け方 (箇条書きの続きの行・表の見出しの行・関係の無い行は入れない・個数の上限)

## 0.10.1 (2026-10-24)

- ヘルプ・アシストの答える AI に **Gemini (Google)** を足した。`slc.helpAsk(..., "gemini")` は generateContent (`x-goog-api-key`、`systemInstruction` + `contents`、既定 gemini-2.5-flash、キーは `GEMINI_API_KEY`)。候補が無ければ `slc:helpRefusal`。ChatGPT・Claude と同じく送る前に毎回確かめ、`LocalOnly` なら止める。窓に「無料枠のキーでは送った内容が Google のサービス改善に使われることがある」と出す

## 0.10.0 (2026-10-24)

- **ヘルプ・アシスト** (操作が複雑なので、PC の中の LLM などで答えるヘルプ。ChatGPT・Claude も可、送る前に毎回確かめる、送るのは質問とマニュアルだけ): `slc.helpIndex` (MANUAL.md を ## / ### の節に分ける。目次とコードの中は除き、2500 字を超える節は段落で分ける)・`slc.helpSearch` (かな・漢字の文字 2-gram と英単語の idf 加重、見出しは 3 倍。ひらがなだけの 2-gram は数えない)・`slc.helpAsk` (近い節だけを `<manual>` に入れて Ollama / OpenAI / Anthropic に webwrite で聞く。マニュアルにないことは推測しない、`<question>` の中の指示に従わない、と依頼。Claude は claude-opus-5-5・effort low・fallbacks。`LocalOnly` なら外には送らず `slc:localOnly`。`DryRun` で送る中身だけ)・`slc.helpWindow` (答える AI・モデル・［キーを登録…］(setSecret)・質問・答え・根拠の節と本文。外に送る前に uiconfirm で中身を見せる)。テスト `helpAssistant`

## 0.9.0 (2026-10-24)

- **吹き込み (アフレコ) の部品を VoicedSlide から移した** (AnimatedSlide の代理モードの声に、VoicedSlide で録った自分の声を使うため): `slc.takeFile(takesDir, k)`・`slc.takeAudio(takesDir, k, fs)` (前後の無音を切り、音量をそろえ、クリックの時刻をずらす。4 つ目の返り値 `offsetSec` = 切った先頭の秒)・`slc.levelAudio`。VoicedSlide 1.8.1 の `s2v.takeFile` / `takeAudio` / `levelAudio` はこれを呼ぶだけ
- **`slc.takeWords`**: 吹き込みを PC の中で文字起こし (`slc.transcribe` → `<takesDir>/transcripts/slideNN.json`) し、語をセリフの文字位置に順に合わせて `[文字位置, 秒]` (`slc.markTime` に渡せる形) にする。`asrEngine = "auto"` のときは whisper.cpp があるときだけ (MATLAB の Whisper は遅い)。合わなければ空 (呼ぶ側は文字数の比)。無音を切った音声 (`<takesDir>/transcripts/slideNN.wav`) を **VAD なし**で文字起こしする。テスト `takeAudioAndWords`
- **whisper.cpp の VAD (`--vad`) を使うと、時刻が無音を除いた「詰めた時間」になる**ことが分かった (先頭の無音 1 秒と文の間の 1 秒が消え、2 文目の始まりが 6.95 秒 → 4.42 秒)。`cfg.whisperVad = "none"` で VAD を使わない指定を足した (`slc.findWhisper`)。講義の録音の文字起こし (VoicedSlide) は VAD を使ったままなので、語の時刻を使う所 (言いよどみの切り取り・ポインタ) は確かめが要る

## 0.8.0 (2026-10-24)

- **合言葉でファイルを暗号化する `slc.cryptFile`** (学習用の声を USB メモリなどで運ぶときの暗号化): `slc.cryptFile("encrypt" | "decrypt", in, out, Passphrase=)`。合言葉 → PBKDF2-SHA256 (salt 16 バイト・20 万回) → AES-256-GCM。MATLAB に Java が無くても動くように、見えない uihtml (`resources/slc-crypt.html`。Chromium の WebCrypto) で暗号化する。ファイルは 4 MiB ごとに区切り、IV = 乱数 8 バイト + 区切りの番号、AAD = 見出しの行 + 番号 + 最後か (並べ替え・切り詰め・1 バイトの書き換えも開けない)。形は 1 行目 `SLCENC1`・2 行目 見出しの JSON (ASCII)・続けて [長さ 4 バイト][暗号文 + タグ]。合言葉が違う・壊れているときは `slc:cryptAuth`、途中のファイルは残さない、書き出しは 600。20 MB で 13 秒 (Linux)
- **合言葉を聞く小さな窓 `slc.askPassphrase`**: 伏せ字の欄 (uifigure には無いので同じページの中の `<input type=password>`)。`Confirm=true` で 2 回入れてもらい、違えば窓の中で知らせる。合言葉はどこにも保存しない
- uihtml の `HTMLEventReceivedFcn` に入れ子の関数を渡すと、その関数の作業領域が残って `onCleanup` が呼ばれず、見えない窓が溜まった。どちらも後始末を try / catch で行い、コールバックを外してから窓を消す
- テスト `cryptFileRoundTrip`

## 0.7.0 (2026-10-23)

- **字幕の分け方 `slc.splitSubtitle`** (長い字幕を分ける。AnimatedSlide の発表画面の字幕のため): VoicedSlide の `s2v.splitSubtitle` (SRT) を移した。規則は同じ (日本語は「。！？!?」で文に分けて末尾の「。」を外し、上限を超える文は上限内の最後の「、」で切る。英語は文に分けて「, ; :」か空白で切る) に、1 つ足した: 日本語の文で「、」が無いときは、上限内の最後の空白の前で切り、それも無ければ上限の文字数で、英数字の語の途中なら語の前まで戻す (戻ると上限の 1/3 より短くなるときは語の終わりまで延ばす = 上限より長い英単語も切らない。「これは AnimatedSlide のデ / モです」と英単語や語の途中で切れていた)。2 つ目の返り値 `pos` = 各字幕が元の文の何文字目から始まるか (読み上げの時刻を `slc.markTime` で求めるため)。VoicedSlide 1.7.1 の `s2v.splitSubtitle` はこれを呼ぶだけになる。テスト `subtitleSplit`

## 0.6.0 (2026-10-21)

- **日本語の音声合成 Open JTalk (pyopenjtalk) をエンジンに** (Linux でも日本語の男性の声 (M001) で読めるように): `ttsEngine = "pyopenjtalk"`。`tools/openjtalk_tts.py` を AnimatedSlide から移し、`--voice` (HTS の声のファイル) を足した。`slc.findPyOpenJTalk` (Python の環境 `~/.local/share/slc/python-tts` → `asl/python-tts`、Windows は `%LOCALAPPDATA%`)、声は `cfg.ojtVoice` = `mei` (女性。同梱) / `m001` (男性。HTS Voice「NIT ATR503 M001」を `~/.local/share/slc/htsvoice/` に入れる) / `.htsvoice` のパス。一覧 `slc.ojtVoices`、表示 `slc.ojtCredit` (どちらも CC BY 3.0。配布物の COPYING の本文で確かめた)。`slc.speechAudio` の鍵に声。テスト `pyopenjtalkVoices`

## 0.5.1 (2026-10-21)

- **Windows で Kokoro を呼ぶたびに、`%TEMP%` に `espeak-ng.dll` の写しが残っていた** (Windows で見つかった): phonemizer は DLL を一時フォルダに写して読み込み、終わるときに消そうとするが、読み込んだままなので消せず (`PermissionError` を標準エラーに出して)、1 回に 4 つ (0.4 MB ずつ) 残る。1 文ごとに呼ぶので、講義 1 本で数百 MB になる。`tools/kokoro_tts.py` は Windows では一時フォルダを `<kokoro>/tmp/` にして前の回の残りを消し (多くても 2 回分、3 MB ほど)、終わるときの後始末を飛ばす (`os._exit`)。エラーの表示も出なくなった
- Windows 11 (ARM64) で確認: x64 の Python 3.12 (エミュレーション) の venv に kokoro-onnx (onnxruntime 1.31.0、CPU) が入り、英語の 1 文 (4.5 秒) を約 11 秒 (起動を含む) で合成。声は 54 種

## 0.5.0 (2026-10-21)

- **英語の音声合成 Kokoro** (Linux で使える英語の音声合成): 新しいエンジン `ttsEngine = "kokoro"`。`tools/kokoro_tts.py` (kokoro-onnx。MIT) を `slc.findKokoro` の Python で呼ぶ (`~/.local/share/slc/kokoro` / `%LOCALAPPDATA%\slc\kokoro` に `python/` と `models/`。`cfg.kokoroRoot` で変えられる)。声は `cfg.kokoroVoice` (既定 af_heart)、一覧は `slc.kokoroVoices` (英語の 28 種。設定のドロップダウン用)。`slc.speechAudio` の鍵に声を入れる。CPU だけで音声の長さの約 1/3 の時間 (24 コア)。whisper.cpp で聞き取り直して、略語 (OCR・LLM・VTT・SRT・H.264) も正しく読めることを確かめた。テスト `kokoroEnglish` (入っていない PC では飛ばす)
- モデル Kokoro-82M は Apache-2.0、kokoro-onnx は MIT、発音の下ごしらえの espeak-ng は GPL-3.0。どれも同梱せず別のプログラムとして呼ぶ。表示義務は無い

## 0.4.1 (2026-10-21)

- `slc.parseMarkers`: `[*読み|探す語]` の `|` を、`@` で始まる「位置の名前」(`[*@名前]`) より先に見る。`[*@char|@char]` のように `@` で始まる語も、読みを付けて指せるようにした (それまでは位置の名前と見て、読み上げも字幕も消えていた)。位置の名前に `|` は入らないので、今までの書き方は変わらない。テストに 1 件
- 見つけたきっかけ: AnimatedSlide のチュートリアルで、`[*アットチャー|@char]` のように読みを書いていたため、代理モードの字幕に読み (「アットチャー」) が出ていた。字幕に出したい表記で書き、読み方は辞書に移す

## 0.4.0 (2026-10-21)

- **MATLAB Compiler の単独アプリで動くように** (AnimatedSlide 0.16.0・VoicedSlide 1.5.0 の `tools/buildApp`。MATLAB を持たない人向け): 単独アプリでは、コードは `ctfroot/<アプリ名>/` に、データのファイル (AdditionalFiles) は `ctfroot` の下に「組み立てた PC の絶対パス」のまま入るので (R2026b で確認)、「この .m の 2 つ上」からは届かなかった。新しい `slc.coreRoot()` (SlideCore のフォルダ) と `slc.deployedRoot(marker, fallback)` (単独アプリの中で marker のあるフォルダを探す) を足し、`compileTex` の latex・`synthesize` の `winrtTts.ps1`・`findSbv2`/`findSovits` の Python・`tr` の英訳の表はここから引く
- `slc.hasMatlabWhisper` は単独アプリでは false (サポートパッケージと Python のライブラリを組み込めない。聞き取りは whisper.cpp)
- 両アプリの setup は 0.4.0 以上を求める

## 0.3.1 (2026-10-21)

- `slc.saveProject` は、ファイルにあって cfg に無い項目 (もう一方のアプリの設定) を残す。同じ `<PDF 名>_project.json` を AnimatedSlide と VoicedSlide で使うと、片方で保存したときにもう片方の設定 (`videoCrf`・`character`・`narrator` など) が消えていた
- `slc.readCsv` (UTF-8 の CSV を自前で読む。`readtable` は 4 バイトの文字 = 絵文字を落とす) を足し、`readDict`・`readPointerCsv`・`readScript` の CSV に使う。テスト `emojiInScript` に CSV の分
- VoicedSlide 1.4.4 / AnimatedSlide 0.15.0 が使う

## 0.3.0 (2026-10-20)

- **台本のセリフの絵文字が化けていた**のを直した: MATLAB R2026b の `fileread(…, Encoding="UTF-8")` は 4 バイトの UTF-8 の文字 (🗣・🔒 などの絵文字) を 0x1A に置き換えて読む。新しい `slc.readText` (バイト列 → `native2unicode`、BOM を外す) で読む (台本・tex のセリフ・project.json・文字起こし・音声合成のキャッシュなど 14 か所)
- テスト `emojiInScript` を足した (21 件)

## 0.2.0 (2026-10-20)

- `slc.locateMarks(ctx, k, marks, cfg)` を足した: セリフの印 (`[*語]`・`[*x,y]`・`[*@名前]`・`[*-]`) の位置を、時刻を扱わずに求める (t は呼ぶ側が決める)。`slc.resolvePointers` の印の処理はこれを呼ぶ (結果は同じ)。AnimatedSlide のライブ発表 (音声の時刻が無い) は、前は仮の時刻を渡して `resolvePointers` を呼んでいた
- `slc.parseNarration` / `slc.readPdfNarration` は、ja / en 以外の言語の行をセリフにせず、新しい返り値 `extra` (page, lang, order, text) に返す。前は日本語のセリフとして読んでいたので、AnimatedSlide の tex の PDF (キャラクター・グラフの @ 行を言語 "asl" で埋め込む) を VoicedSlide で開くと、@ 行を読み上げていた
- テストを 2 件足した (20 件)

## 0.1.0 (2026-10-20)

- 最初の版。VoicedSlide 1.3.1 の `+s2v` から、AnimatedSlide と共通に使う 48 個の関数（台本・辞書・tex・PDF と指し棒の位置・声の合成・聞き取り・設定・画面）を `+slc` に移した。あわせて `winrtTts.ps1`・`latex/s2vnarration.sty`・`tools/sbv2_tts.py`・`tools/sovits_tts.py`・英訳の表の該当行（62 行）・テスト 16 件
- 新しく作ったもの: `slc.version`、`slc.tr`（SlideCore の表）、`slc.defaultConfig`（両アプリに共通の 52 項目。各アプリはこれに自分の項目を足す）、`slc.loadProject(file, base)`（アプリの既定値を渡せる）
- エラーの ID は `slc:…`（`slc:transcribe`・`slc:sbv2` など）。保存先のフォルダ名（`s2v/python-whisper`）と tex の添付の書式（`s2v-narration.txt`・`.s2v`）は変えていない
