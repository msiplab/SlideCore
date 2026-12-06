# アドオンの作り方

アドオンは、VoicedSlide・AnimatedSlide・RefactoredSlide に足すものをまとめたフォルダです。だれでも作れます。中に入れられるものは次のとおりです。

- キャラクター
- プラグイン
- TeX のテーマ
- 設定の値

アドオンの登録は 3 つのアプリで共通です。1 つのアプリで足せば、ほかのアプリでも使えます。

## 1. ひな形を作る

アプリの［アドオン…］を開きます。窓の下の欄に id を書き、［ひな形を作る…］を押します。MATLAB で作る場合は、次のように書きます。

```matlab
slc.newAddon("mylab", Folder="D:\addons", Apps=["AnimatedSlide", "VoicedSlide"], Register=true)
```

次のフォルダができます。使わないフォルダは消してかまいません。アプリは、あるものだけを使います。

```
mylab/
├─ slideaddon.json   … 目印（必須）
├─ README.md
├─ settings.json     … 設定の値
├─ characters/       … キャラクター（AnimatedSlide）
├─ plugins/          … プラグイン（AnimatedSlide）
└─ latex/            … TeX の検索先に足すフォルダ
```

## 2. slideaddon.json

```json
{
  "id": "mylab",
  "name": "研究室のアドオン",
  "nameEn": "My lab add-on",
  "version": "1.0.0",
  "description": "研究室の beamer テーマとマスコット",
  "descriptionEn": "Lab beamer theme and mascot",
  "apps": ["AnimatedSlide", "VoicedSlide", "RefactoredSlide"],
  "minCore": "0.19.0"
}
```

| 項目 | 意味 |
|---|---|
| `id` | 英字で始まる英数字・`-`・`_`。同じ id のアドオンは、先に見つかった方だけを使います |
| `name` / `nameEn` | 一覧に出す名前。英語の画面では `nameEn` を出します |
| `version` | アドオンの版 |
| `description` / `descriptionEn` | 一覧で選んだときに出す説明。英語の画面では `descriptionEn` を出します |
| `apps` | 使うアプリ。省くか `"*"` にすると、すべてのアプリで使います |
| `minCore` | 必要な SlideCore の版。今の SlideCore がこれより古いと、一覧に「使えない」と出て、使われません |

## 3. 中に入れるもの

### キャラクター（`characters/<id>/`）
AnimatedSlide で使います。利用者が描いたキャラクターと同じ形で、`character.json` と `parts/` の画像を入れます。見本は AnimatedSlide の `characters/msip/` です。キャラクターは「登場する人」のタブの姿の一覧に出ます。

### プラグイン（`plugins/<id>/`）
AnimatedSlide で使います。利用者のプラグインと同じ扱いで、入れられるのは次の 2 種類です。作り方は AnimatedSlide の `docs/PLUGINS.md` にあります。

- **宣言だけ**（`"type": "preset"`）: `@` 行のひな形と画像。
- **MATLAB のコード**（`"type": "matlab"`）: 初めて使うときに、アプリが実行してよいか確かめます。コードが変わったら、もう一度確かめます。

ページで動く JS・CSS は、アドオンに入れても使いません。他の人の資料（PWA・1 ファイルの HTML）でコードを動かさないためです。組み込みのプラグインや先に読まれたプラグインと、同じ id や同じ `@` 行の語を使うプラグインも使いません。

### TeX のテーマ（`latex/`）
`.sty` や beamer のテーマを入れます。tex を組版するとき、アプリはこのフォルダを TeX の検索先（`TEXINPUTS`）に足します。下のフォルダも探すので、`.sty` を tex のフォルダに写さなくても `\usepackage{…}`・`\usetheme{…}` で読めます。

### 設定の値（`settings.json`）

```json
{
  "AnimatedSlide": { "shareLink": "https://…" },
  "*": { "shareLink": "https://…" }
}
```

アプリの名前のグループを先に見て、なければ `"*"` のグループを見ます。アプリや道具は `slc.addonSetting("AnimatedSlide", "shareLink", "")` で読みます。今使っている名前は次のとおりです。

| 名前 | 使う所 |
|---|---|
| `shareLink` | `tools/buildApp` が単独アプリの README.txt に書く、共有フォルダのリンク |
| `toolsFolder` | ツールボックス・単独アプリを置く共有フォルダの名前（`tools/buildApp` の README.txt。無ければ仮の名前 `slidetools`） |
| `driveFolder` | フォルダの形を写す MATLAB Drive のフォルダの名前（`tools/publishToMatlabDrive`。無ければアプリ名の小文字） |

## 4. 使う・配る

- **足す**: アプリの［アドオン…］→［追加 (フォルダ)…］で、`slideaddon.json` のあるフォルダを選びます。フォルダは選んだ場所のまま使われます。git で管理しているアドオンなら、pull するだけで新しい中身になります。
- **zip で配る**: フォルダを zip に固めて渡します。受け取った人は［取り込む (zip)…］で取り込みます。取り込んだものは、Windows では `%LOCALAPPDATA%\slc\addons`、ほかの OS では `~/.local/share/slc/addons` に入ります。
- **外す**: ［外す］で登録を外します。追加したフォルダは消しません。取り込んだものはフォルダごと消します。

非公開のもの（似顔絵・研究室の中だけのリンク・学習用の声など）は、公開しないリポジトリのアドオンに入れて、アプリのリポジトリには入れません。

## 5. MATLAB から使う

| 関数 | すること |
|---|---|
| `slc.addons(App=…)` | 使えるアドオンの一覧。`All=true` なら使えないものも |
| `slc.addAddon(folder)` / `slc.removeAddon(idかfolder)` | フォルダを登録する / 登録を外す（フォルダは消しません。取り込んだものは、窓の［外す］で消します） |
| `slc.importAddon(zip)` | zip を取り込む。同じ id を取り込んであるときは `Replace=true` で入れ替えます |
| `slc.newAddon(id, …)` | ひな形を作る |
| `slc.addonDirs(kind, app)` | `characters`・`plugins`・`latex` のフォルダの一覧 |
| `slc.addonSetting(app, name, default)` | `settings.json` の値 |
| `slc.addonPaths()` / `slc.userAddonsDir()` | 登録したフォルダの一覧 / 取り込み先のフォルダ |
| `slc.addonWindow(App=…)` | アドオンの窓 |

登録は MATLAB の設定（`getpref("SlideCore", "addons")`）に覚えます。テストでは、次の環境変数を使って、利用者の登録に触れないようにします。

- `SLC_ADDONS`: 登録の代わりに使うアドオンのフォルダ。区切りは `pathsep`。これがある間は、登録を変えられません
- `SLC_ADDONS_DIR`: 取り込み先
- `SLC_ADDONS_GROUP`: 登録を覚える MATLAB の設定のグループの名前（既定は `SlideCore`）
