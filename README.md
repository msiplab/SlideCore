# SlideCore

バージョン 1.0.0 (2026-12-06)。変更点は [CHANGELOG.md](CHANGELOG.md) を参照してください。

4 つのアプリが共通に使う MATLAB の部品です。単独のアプリではありません。

| アプリ | 何をするか |
|---|---|
| [VoicedSlide](https://github.com/msiplab/VoicedSlide) | スライドとセリフから、ナレーション付きの動画を作る |
| [AnimatedSlide](https://github.com/msiplab/AnimatedSlide) | キャラクターと声を重ねる、ライブ発表のビューワー |
| [RefactoredSlide](https://github.com/msiplab/RefactoredSlide) | PDF や beamer の TeX を、PowerPoint で直せるスライドにする |
| [CraftedSlide](https://github.com/msiplab/CraftedSlide) | スライドと台本から、Minecraft（Education・統合版）のワールドとブラウザ版の HTML を作る（公開の準備中） |

## 入っているもの

| 分野 | おもな関数・ファイル |
|---|---|
| 台本と読み替え辞書 | `slc.readScript`・`slc.parseMarkers`・`slc.readDict`・`slc.ttsText` |
| tex (beamer) のセリフ | `latex/s2vnarration.sty`・`slc.compileTex`・`slc.readPdfNarration` |
| PowerPoint (.pptx) のノートと段階 | `slc.readPptxNotes`・`slc.pptxAnimation`・`slc.pptxToPdf` |
| PDF の画像化と、指し棒の位置探し | `slc.pdfToImages`・`slc.contentBox`・`slc.pointerContext`・`slc.resolvePointers`・`slc.slideText` |
| 声の合成 | `slc.synthesize`・`slc.speechAudio` |
| BGM と効果音 | `slc.mixAudio`・`slc.soundEffect`・`slc.soundNames`・`slc.readAudio` |
| 聞き取り | `slc.transcribe`・`slc.findWhisper`・`slc.readTranscript`・`slc.micDevices` |
| アドオン | `slc.addons`・`slc.addAddon`・`slc.removeAddon`・`slc.importAddon`・`slc.newAddon`・`slc.addonWindow` |
| ファイルの署名 | `slc.signKeys`・`slc.signFile`・`slc.verifyFile`・`slc.signWindow` |
| 設定と画面 | `slc.defaultConfig`・`slc.loadProject`・`slc.saveProject`・`slc.tr`・`slc.uiLang`・`slc.uiTheme` |

補足は次のとおりです。

- 台本の記法は、`# slide N`・`[*語]`・`@en`・`[!効果音の名前]` です。
- 声の合成は、Windows 標準・WinRT・クラウド・外部コマンド・GPT-SoVITS・Style-Bert-VITS2 を選べます。
- BGM は、話している間に自動で小さくし、繰り返しとフェードができます。
- 各関数の使い方は、MATLAB で `help slc.readScript` のように見られます。

## 使い方

アプリのフォルダの隣（同じ親フォルダ）に、`SlideCore` という名前で置きます。アプリは起動するときに SlideCore を探して MATLAB のパスに足します。

```bash
git clone https://github.com/msiplab/SlideCore.git        # アプリと同じ親フォルダに
git clone https://github.com/msiplab/AnimatedSlide.git    # 使うアプリ（VoicedSlide・RefactoredSlide も同じ）
```

git を使わないときは、GitHub の［Code］→［Download ZIP］で取り、展開したフォルダの名前を `SlideCore`（アプリは `AnimatedSlide` など）に直します。

| アプリ | 起動（MATLAB でアプリのフォルダに移ってから） | SlideCore を探す関数 |
|---|---|---|
| VoicedSlide | `VoicedSlideApp` | `vsSetup` |
| AnimatedSlide | `AnimatedSlideApp` | `aslSetup` |
| RefactoredSlide | `RefactoredSlideApp` | `rcsSetup` |
| CraftedSlide | `CraftedSlideApp` | `crsSetup` |

SlideCore を探す順は次のとおりです。ほかの場所に置くときは、環境変数 `SLIDECORE_ROOT` を設定します。

1. アプリのフォルダの中の `SlideCore/`
2. 隣の `SlideCore`
3. 環境変数 `SLIDECORE_ROOT` のフォルダ

VoicedSlide・AnimatedSlide・RefactoredSlide は SlideCore 0.19.0 以上、CraftedSlide は 1.0.0 以上が要ります。古いと、起動のときにエラーで知らせます。

SlideCore だけの配布ファイルはありません。入っているかどうかは、アプリの取り方で決まります。

| アプリの取り方 | SlideCore |
|---|---|
| Releases のツールボックス (`<アプリ名>-<版>.mltbx`) | 入っている (`SlideCore/`)。別に置かなくてよい |
| clone や ZIP | 入っていない。上のように隣に置く |
| 配る人が作ったフォルダの形・単独アプリ | 入っている |

ツールボックスは、各アプリの Releases (`https://github.com/msiplab/<アプリ名>/releases`) にあります。フォルダの形は各アプリの `tools/publishToMatlabDrive`、単独アプリは `tools/buildApp` (MATLAB Compiler が要ります) で、配る人が作ります。単独アプリは公開の場所では配っていません。

単体テストは次のように実行します。

```matlab
addpath("SlideCore"); runtests("SlideCore/tests")
```

## アドオン

VoicedSlide・AnimatedSlide・RefactoredSlide には、アドオンを足せます。アドオンは、キャラクター・プラグイン・TeX のテーマ・設定の値をまとめたフォルダです。各アプリの［アドオン…］から足したり外したりできます。登録は 3 つのアプリで共通です（CraftedSlide はアドオンを使いません）。だれでも作れます。作り方は [ADDONS.md](ADDONS.md) にあります。

## 開発について

開発には MATLAB Agentic Toolkit と Claude Code を利用しました。

## 書き出したファイルの署名

作者が、自分の書き出したファイル（PDF・HTML・`.aslpres`・`.pptx` など）に署名を付け、受け取った人が「その鍵の持ち主が書き出したもので、書き換えられていない」ことを確かめるための部品です。

```matlab
[pub, priv, fp] = slc.signKeys(folder, "taro", Author="山田 太郎", Passphrase="合言葉");   % 1 回だけ。fp が鍵の指紋
slc.signFile("講義.pdf", priv, Passphrase="合言葉");     % 講義.pdf.slcsig ができる。2 つをいっしょに配る
r = slc.verifyFile("講義.pdf", Key=fp);                  % r.ok・r.reason・r.fingerprint
```

- 秘密の鍵（`…_sign_private.json`）は作者だけが持ちます。資料・共有フォルダ・git に入れません。
- 鍵の指紋（`XXXX-XXXX-…` の 8 組）を、本人のサイトなど公式の場所に載せます。受け取った人は、署名の鍵の指紋がそれと同じかで、本人のものかを確かめます。名前の欄は署名した人が書いたもので、本人の証明にはなりません。
- MATLAB の無い人は、[resources/slc-sign.html](resources/slc-sign.html) をブラウザで開き、ファイルと `.slcsig` を落として確かめます（ファイルはその PC の中で読むだけで、どこにも送りません）。
- 署名の無い偽物が出回ること自体は止められません。「本人の資料には署名があり、無いものは本人のものではない」と公式の場所に書いておきます。動画サイトなどで作り直された（再エンコードされた）ファイルは、中身が変わるので確かめられません。

## 公式の配布元

- 公式の配布元は、このリポジトリ（<https://github.com/msiplab/SlideCore>）だけです（各アプリの Releases のツールボックスにも同梱しています）。ほかの場所で配られているものの中身は、作者は保証しません。
- リリースのタグには、作者の署名を付けています（`git tag -v v<版>`）。
- ライセンスが許すのは、ソフトウェアの利用・改変・再配布です。作者や研究室（MSIP Lab, Niigata University）の名前を、改変したものの宣伝や保証に使う許可は含みません。改変して配るときは、改変したものであることが分かるようにしてください。
- 作者や研究室を名乗る偽の配布物や、書き換えられた配布物を見つけたら、[Issues](https://github.com/msiplab/SlideCore/issues) で知らせてください。

## ライセンス

MIT License（[LICENSE](LICENSE)）。Copyright (c) 2026 Shogo Muramatsu

次の 2 つのファイルは、外の音声合成を別のプログラムとして呼びます。音声合成そのものは同梱していません。

| ファイル | このファイルのライセンス | 呼ぶもの |
|---|---|---|
| `tools/kokoro_tts.py` | MIT | Kokoro-82M (Apache-2.0)・kokoro-onnx (MIT)・espeak-ng (GPL-3.0) |
| `tools/sbv2_tts.py` | AGPL-3.0-or-later | Style-Bert-VITS2 (AGPL-3.0)。読み込んで使うので、このファイルも AGPL です |
