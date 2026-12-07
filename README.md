# seisho / 清書

清書。リポジトリの `.qd` を [Quarkdown](https://github.com/iamgio/quarkdown) で PDF にし (スライドは発表用の HTML と配る用の PDF)、同じブランチの `pdf/` フォルダ (と、指定すれば OneDrive などの送り先) に置く GitHub Action。

## 使い方

```yaml
# .github/workflows/pdf.yml
on:
  push:
    branches: [main]

permissions:
  contents: write

# 続けて push したときに PDF のコミットがぶつからないように
concurrency: pdf

jobs:
  pdf:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: 5ym/seisho@v2
```

| 入力 | 既定 | 内容 |
| --- | --- | --- |
| `output-dir` | `pdf` | PDF を置くフォルダ。`.qd` と同じフォルダ構造でこの下に置き、コミットして push する |
| `default-setup` | `true` | 既定の設定 ([_setup.qd](_setup.qd)) を各文書の先頭に足す |
| `rclone-config` | | `rclone.conf` の中身。`rclone-remote` と一緒に指定すると、そこへも PDF を送る |
| `rclone-remote` | | PDF を送る先 (例 `onedrive:Documents/report`) |
| `pages` | `false` | `true` なら PDF とスライドを一覧のページと一緒に GitHub Pages に出す |
| `quarkdown-major` | `2` | この系列の最新リリースを使う |

動きの細かいところは [docs/spec.md](docs/spec.md) にまとめています。

## 書き方

`.qd` をそのまま書けば、A4・日本語・BIZ UDP明朝などの既定の設定 ([_setup.qd](_setup.qd)) が先頭に足されて PDF になります。変えたいところだけ文書の中で同じ関数を呼べば上書きできます (後に書いたほうが効きます)。記法は [sample.qd](sample.qd) と [wiki](https://quarkdown.com/wiki/) を参照。

- 日本語フォントは同梱されていないので `.font` で指定しています。コード用も指定しないと、コード中の日本語が豆腐になります。
- Mermaid の図の中は日本語が出ません。ラベルは英数字で書いてください。

## スライド

文書に `.doctype {slides}` と書く (またはリポジトリ直下の `_seisho.qd` に書く) とスライドとして扱い、2 つ作ります。

- **発表用の HTML**: `pdf/<名前>.slides/index.html`。ブラウザで開いて発表します (段階表示や切り替えの動きもそのまま)。既定の設定は [_setup-slides.qd](_setup-slides.qd) (16:9・BIZ UDPゴシック・大きめの文字)
- **配る用の PDF**: `pdf/<名前>.pdf`。スライドの区切り (`<<<`) と `.slides` を外し、A4 の文書として続けて読める形にします。既定の設定は [_setup-handout.qd](_setup-handout.qd) (A4・BIZ UDPゴシック・見出しの番号なし)

スライドは `<<<` の行で区切ります。書き方は [sample-slides.qd](sample-slides.qd) を参照。

カンペは、スライドの中に行頭から `.speakernote` と書き、その下に字下げして書きます。

- 発表用の HTML では、S キーで開く発表者の画面にだけ出ます (ブラウザで直接開いたファイルでは開けないので、GitHub Pages などのサーバから開く)
- カンペがあれば、スライド 1 枚ごとにカンペを添えた PDF を `pdf/<名前>.notes.pdf` にも作ります。手元の端末や紙で見る用です。GitHub Pages には出しません
- 配る用の PDF からは外します。カンペは文書そのものに書いてください (`.include` 先のカンペは扱えません)
- リポジトリが公開なら、カンペも `.qd` と `pdf/` から誰でも読めます

- 段階表示の `.fragment` はスライドでしか使えないので、配る用の PDF では外して中身だけ残します。外せるのは行頭に書いたものだけです。`.row` などの字下げの中に入れると、配る用の PDF が作れずに失敗します。

## リポジトリ共通の設定とデザイン

リポジトリ直下に置いたものが、全部の文書に効きます (既定の設定の後、文書の前に足します)。変えると全部の文書を作り直します。

| ファイル | 効く先 |
| --- | --- |
| `_seisho.qd` | 全部の文書 (スライドの配る用の PDF も) |
| `_seisho.css` | 全部の文書 |
| `_seisho-slides.qd` | スライドの HTML だけ |
| `_seisho-slides.css` | スライドの HTML だけ |

CSS は Quarkdown の `.css` で読み込みます。見出しの色や帯、余白などを変えられます。

Quarkdown の `.css` は宣言にすべて `!important` を付けます。`@keyframes` の中の `!important` はブラウザが捨てるので、CSS アニメーションの keyframes は `.css` に書いても空になります。keyframes だけは `<style>` で書いた HTML のファイルを作り、文書の中 (最初のスライドの中。区切りの前に置くと空のスライドが 1 枚増えます) で `.html {.read {anim.html}}` として読んでください。動かす指定 (`animation`) は `.css` に書けます。

配る用の PDF とカンペの PDF も、アニメーションの始めの姿で描かれます。素の姿を動き終わった姿にし、`html.print-pdf` (reveal.js が印刷のときに付ける) では `animation: none` にしてください。

## GitHub Pages に出す

`pages: true` にすると、`output-dir` の中身 (PDF とスライドの HTML) に一覧のページ (`index.html`) を足して GitHub Pages に出します。一覧には文書ごとにタイトル (`.docname`) と、スライドなら発表用の HTML、配る用の PDF へのリンクが並びます。

1. リポジトリの Settings → Pages の Source を「GitHub Actions」にする (`gh api -X POST repos/<owner>/<repo>/pages -f build_type=workflow` でも同じ)
2. ワークフローに権限と environment を足す:

```yaml
permissions:
  contents: write
  pages: write
  id-token: write

jobs:
  pdf:
    runs-on: ubuntu-latest
    environment:
      name: github-pages
      url: ${{ steps.seisho.outputs.page-url }}
    steps:
      - uses: actions/checkout@v7
      - id: seisho
        uses: 5ym/seisho@v2
        with:
          pages: true
```

非公開のリポジトリでも、出したページは誰でも見られます (GitHub の有料プランで、見られる人を絞れる場合を除く)。

## OneDrive などにも置く

送り先は [rclone](https://rclone.org/) の設定で決めます (OneDrive・Google Drive・Dropbox・S3 など)。

1. 手元で `rclone config` を実行し、送り先 (例 `onedrive`) を作る。ブラウザでのログインが求められます
2. できた設定 (`rclone config file` で場所が出ます) をリポジトリの secret にする: `gh secret set RCLONE_CONFIG < ~/.config/rclone/rclone.conf`
3. ワークフローに足す:

```yaml
      - uses: 5ym/seisho@v2
        with:
          rclone-config: ${{ secrets.RCLONE_CONFIG }}
          rclone-remote: onedrive:Documents/report
```

OneDrive のログインは、使わないまま 90 日ほど経つと切れます。切れたら手元で `rclone config reconnect onedrive:` をして、secret を入れ直してください。

## 手元で確認

[インストール](https://github.com/iamgio/quarkdown#getting-started)して `quarkdown c 文書.qd -w -p --allow global-read` でライブプレビュー、`--pdf` で PDF です。手元では既定の設定が足されないので、同じ見た目で確かめたいときは文書の先頭に [_setup.qd](_setup.qd) の中身を写すか `.include` してください。VS Code なら公式拡張 [Quarkdown](https://marketplace.visualstudio.com/items?itemName=quarkdown.quarkdown-vscode) に `"quarkdown.additionalCompilerOptions": "--allow global-read"` を設定します。

## v1 から移る

v1 は `pdf` ブランチに置いていました。`5ym/seisho@v2` に変え、入力の `pdf-branch`・`source-branch` を外して push すると、最初の実行で全ての PDF を `pdf/` に作ります。`pdf` ブランチは要らなくなるので消してください。
