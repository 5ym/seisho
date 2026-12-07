# 仕様

- `push` と `workflow_dispatch` で、ブランチに乗った状態で使えます (`pull_request` には対応していません)。PDF は呼ばれたブランチにコミットして push します。GITHUB_TOKEN で push したコミットは次のワークフローを起動しないので、変換がくり返されることはありません。
- `.qd` と同じフォルダ構造・同じ名前で `output-dir` (既定 `pdf`) の下に PDF を置きます。
- 前回変換したコミットを `<output-dir>/.seisho` に記録し、そこからの差分だけを変換します。消した `.qd` の PDF は消し、リネームは消して作り直します。全部作り直したいときは `.seisho` (かフォルダごと) を消して push します。差分を取るため、浅い clone なら履歴を取り直します。
- `_` で始まるファイルは単体では変換しません。`.include` で読み込む分割用のファイルに使います。
- 設定を先頭に足した写しを同じフォルダに `.seisho.<名前>.qd` として作って変換し、終わったら消します。相対パスはそのまま使えます。足すのは順に、既定の設定 (`default-setup` が `true` のとき [_setup.qd](../_setup.qd)、スライドの HTML は [_setup-slides.qd](../_setup-slides.qd))、リポジトリ直下の `_seisho.qd`・`_seisho.css`、スライドの HTML なら `_seisho-slides.qd`・`_seisho-slides.css` です。CSS は文書のフォルダからの相対パスで `.css {.read {...}}` として足します。先頭に足したぶん、`--strict` のエラーの行番号はずれます。
- リポジトリ直下の `_seisho.qd`・`_seisho.css`・`_seisho-slides.qd`・`_seisho-slides.css` が前回から変わっていたら、全部の `.qd` を作り直します。
- 文書か `_seisho.qd` に `.doctype {slides}` の行があればスライドとして扱います。カンペ (行頭の `.speakernote`) があれば、`.slides speakernotes:{yes}` と、カンペの欄を本文の字体にする CSS (reveal.js の既定の Helvetica では日本語が出ないため) を足したスライドの PDF を `<output-dir>/<名前>.notes.pdf` に作ります (無くなったら消す。Pages には出さない。rclone では送る)。配る用の PDF では行頭の `.speakernote` を中身ごと外します。HTML を `<output-dir>/<名前>.slides/` に作り (前のものは消して置き換える)、配る用の PDF は `.doctype`・`.slides` の行と、区切りの `<<<`・`.pagebreak` の行を外し、行頭の `.fragment` を外して中身の字下げを戻したものを、配る用の既定の設定 ([_setup-handout.qd](../_setup-handout.qd)。`default-setup` が `false` なら `.doctype {paged}` だけ) で作ります。スライドでなくなった文書と、消した文書の `.slides/` は消します。rclone で送るのは PDF (カンペの PDF を含む) だけで、スライドの HTML は送りません。カンペは文書そのものに行頭から書いたものだけを数えます (`.include` 先のカンペは数えず、配る用の PDF でも外せません)。
- `--strict` で変換するので、未定義の関数などがあれば失敗します。
- `rclone-config` と `rclone-remote` を指定すると、変換した PDF を送り先にも同じフォルダ構造で送り、消した `.qd` の PDF は送り先からも消します。送り先にある他のファイルには触りません。送り先で空になったフォルダは残ります (送り先の無関係な空フォルダまで消さないため)。送るのはコミットより先で、送れなかったときはジョブを失敗させて `.seisho` を進めないので、次の実行でまた送ります。
- `pages` が `true` のときは、変換が無い回も含めて毎回、`output-dir` の写しから `.seisho` を除き、一覧のページ (`index.html`。文書ごとに `.docname` のタイトル、スライドの HTML と PDF へのリンク。パスの逆順) を足して、[upload-pages-artifact](https://github.com/actions/upload-pages-artifact) と [deploy-pages](https://github.com/actions/deploy-pages) で出します。出したページの URL は出力 `page-url` です。
- Quarkdown は `quarkdown-major` の系列の最新リリースを [setup-quarkdown](https://github.com/quarkdown-labs/setup-quarkdown) で入れ、版ごとに `actions/cache` でキャッシュします。PDF は HTML をヘッドレス Chrome で描くので LaTeX は要りません。
