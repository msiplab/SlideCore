# SlideCore

バージョン 1.0.0 (2026-12-06)。変更点は [CHANGELOG.md](CHANGELOG.md) を参照してください。

[VoicedSlide](https://github.com/msiplab/VoicedSlide)（ナレーション動画）・[AnimatedSlide](https://github.com/msiplab/AnimatedSlide)（ライブ発表のビューワー）・[RefactoredSlide](https://github.com/msiplab/RefactoredSlide)（PowerPoint で直せるスライドにする）が共通に使う MATLAB の部品です。単独のアプリではありません。

> **GitHub のリポジトリは公開しています**（[msiplab/VoicedSlide](https://github.com/msiplab/VoicedSlide)・[msiplab/AnimatedSlide](https://github.com/msiplab/AnimatedSlide)・[msiplab/RefactoredSlide](https://github.com/msiplab/RefactoredSlide)・[msiplab/SlideCore](https://github.com/msiplab/SlideCore)）。SlideCore は 3 つのアプリの共通の部品です。

- 台本（`# slide N`・`[*語]`・`@en`）と読み替え辞書: `slc.readScript`・`slc.parseMarkers`・`slc.readDict`・`slc.ttsText`
- tex（beamer）のセリフ: `latex/s2vnarration.sty`・`slc.compileTex`・`slc.readPdfNarration`
- PowerPoint（.pptx）のノートのセリフとアニメーションの段階: `slc.readPptxNotes`・`slc.pptxAnimation`・`slc.pptxToPdf`（0.16.0 で VoicedSlide から移した）
- PDF の画像化と、指し棒の位置探し: `slc.pdfToImages`・`slc.contentBox`・`slc.pointerContext`・`slc.resolvePointers`・`slc.slideText`
- 声の合成: `slc.synthesize`・`slc.speechAudio`（Windows 標準・WinRT・クラウド・外部コマンド・GPT-SoVITS・Style-Bert-VITS2）
- BGM と効果音: `slc.mixAudio`（ダッキング・繰り返し・フェード）・`slc.soundEffect`（内蔵の効果音と登録した音）・`slc.soundNames`・`slc.readAudio`。台本の `[!名前]` は `slc.parseMarkers` の 3 つ目の出力
- 聞き取り: `slc.transcribe`・`slc.findWhisper`・`slc.readTranscript`・`slc.micDevices`
- アドオン（キャラクター・プラグイン・TeX のテーマ・設定の値を足すフォルダ）: `slc.addons`・`slc.addAddon`・`slc.removeAddon`・`slc.importAddon`・`slc.newAddon`・`slc.addonWindow`（[ADDONS.md](ADDONS.md)）
- 設定と画面: `slc.defaultConfig`（VoicedSlide と AnimatedSlide に共通の項目）・`slc.loadProject`・`slc.saveProject`・`slc.tr`・`slc.uiLang`・`slc.uiTheme`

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

探す順は、アプリのフォルダの中の `SlideCore/` → 隣の `SlideCore` → 環境変数 `SLIDECORE_ROOT` のフォルダです。ほかの場所に置くときは `SLIDECORE_ROOT` を設定します。3 つのアプリとも SlideCore 0.19.0 以上が要ります。古いと、起動のときにエラーで知らせます。

各アプリのツールボックス（`<アプリ名>-<版>.mltbx`）は、そのアプリの GitHub の Releases（`https://github.com/msiplab/<アプリ名>/releases`）にあります。ツールボックスには SlideCore が `SlideCore/` として入っているので、別に置かなくてかまいません。clone や ZIP で取ったアプリには入っていないので、上のように隣に置きます。SlideCore だけの配布ファイルはありません。

配る人が各アプリの `tools/publishToMatlabDrive`（フォルダの形）・`tools/buildApp`（単独アプリ。MATLAB Compiler が要ります）で作ったものにも、SlideCore が入っています。単独アプリは公開の場所では配っていません。

```matlab
addpath("SlideCore"); runtests("SlideCore/tests")   % 単体テスト
```

## アドオン

3 つのアプリには、アドオンを足せます。アドオンは、キャラクター・プラグイン・TeX のテーマ・設定の値をまとめたフォルダです。各アプリの［アドオン…］から足したり外したりできます。登録は 3 つのアプリで共通です。だれでも作れます。作り方は [ADDONS.md](ADDONS.md) にあります。

## 開発について

開発には MATLAB Agentic Toolkit と Claude Code を利用しました。

## ライセンス

MIT License（[LICENSE](LICENSE)）。Copyright (c) 2026 Shogo Muramatsu

`tools/kokoro_tts.py`（英語の音声合成 Kokoro を呼ぶ。MIT）は、Kokoro-82M（Apache-2.0）・kokoro-onnx（MIT）・espeak-ng（GPL-3.0）を別のプログラムとして使い、どれも同梱しません。

ただし `tools/sbv2_tts.py` は AGPL-3.0 の Style-Bert-VITS2 を読み込むので、このファイルは GNU Affero General Public License v3.0（AGPL-3.0-or-later）です。Style-Bert-VITS2 そのものは入っていません（別のプログラムとして呼びます）。
