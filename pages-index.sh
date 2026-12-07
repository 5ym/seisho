#!/usr/bin/env bash
# GitHub Pages に出す一覧のページを作る。$1 は output-dir、$2 は出力先のフォルダ (output-dir の写し)。
# 文書ごとに 1 行で、タイトル (.docname) と、スライドなら発表用の HTML、それから配る用の PDF へのリンクを並べる。
# フォルダは日付から始めることが多いので、新しいものが上に来るよう逆順に並べる。
set -euo pipefail
out=$1
site=$2

esc() {
  sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'
}

# リンク先は / 以外を percent-encode する (空白・#・?・% の入ったパスでも飛べるように)
url() {
  jq -rn --arg s "$1" '$s | @uri | gsub("%2F"; "/")'
}

repo=${GITHUB_REPOSITORY#*/}
title=$(printf '%s' "$repo" | esc)

rows=""
while IFS= read -r pdf; do
  rel=${pdf#"$out"/}
  base=${rel%.pdf}
  src="$base.qd"
  name=""
  if [ -f "$src" ]; then
    name=$(sed -n 's/^\.docname[[:space:]]*{\(.*\)}[[:space:]]*$/\1/p' "$src" | head -n 1)
  fi
  [ -n "$name" ] || name=$base
  links=""
  if [ -f "$out/$base.slides/index.html" ]; then
    links="<a href=\"$(url "$base.slides/" | esc)\">スライド</a>"
  fi
  links="$links<a href=\"$(url "$rel" | esc)\">PDF</a>"
  rows="$rows<li><span class=\"name\">$(printf '%s' "$name" | esc)</span><span class=\"path\">$(printf '%s' "$base" | esc)</span><span class=\"links\">$links</span></li>
"
done < <(find "$out" -name '*.pdf' ! -name '*.notes.pdf' -type f | LC_ALL=C sort -r)

[ -n "$rows" ] || rows='<li class="empty">まだ文書はありません</li>'

cat > "$site/index.html" <<EOF
<!doctype html>
<html lang="ja">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$title</title>
<style>
  :root {
    color-scheme: light dark;
    --bg: light-dark(#fff, #0b0c0f);
    --fg: light-dark(#232831, #dfe3eb);
    --muted: light-dark(#555e70, #9aa3b5);
    --hover: light-dark(#eff1f4, #1a1d24);
    --primary: light-dark(#0172ad, #01aaff);
  }
  body {
    margin: 0 auto;
    max-width: 48rem;
    padding: 2rem 1rem;
    background: var(--bg);
    color: var(--fg);
    font: 16px/1.6 "BIZ UDPGothic", "Hiragino Sans", "Noto Sans JP", system-ui, sans-serif;
    word-break: auto-phrase;
  }
  h1 { font-size: 1.5rem; margin: 0 0 1.5rem; }
  ul { list-style: none; margin: 0; padding: 0; display: grid; gap: 0.375rem; }
  li { display: grid; grid-template-columns: 1fr auto; gap: 0 1rem; padding: 0.5rem 0.75rem; border-radius: 0.5rem; }
  li:hover { background: var(--hover); }
  .path { grid-row: 2; color: var(--muted); font-size: 0.875rem; }
  .links { grid-row: 1 / 3; grid-column: 2; display: flex; gap: 1rem; align-items: center; }
  a { color: var(--primary); }
  a:focus-visible { outline: 2px solid var(--primary); outline-offset: 2px; }
  .empty { color: var(--muted); }
</style>
</head>
<body>
<h1>$title</h1>
<ul>
$rows</ul>
</body>
</html>
EOF
