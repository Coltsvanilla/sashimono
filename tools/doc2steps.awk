# docs/ch*-commands*.md の bash の枠から、scripts/lfs/ 用の step ブロックを作る(一度だけ使う変換器)。
#
#   awk -v prefix=ch08 -f tools/doc2steps.awk docs/ch08-commands-1.md > 出力
#
# 変換の規則
#   - `echo "=== OK: 名前 ===` を含む枠だけを取り出す(確認用の枠や、貼り付け用の枠は捨てる)
#   - `if [ ...` で始まる枠は、貼り付け用の安全装置つきなので、手で書き直す(捨てる)
#   - 行末の `&&` を外す(失敗したら set -e で止まる)
#   - テストを実行する行は、RUN_TESTS=1 のときだけ動くようにくるむ
#   - `echo "=== OK:` の行は、テスト結果(test=$T)を表示するもの以外は捨てる
# 出力が手に負えない形(複数行のテスト)のときは、標準エラーに警告を出す。

function slug(s) {
  s = tolower(s)
  gsub(/[^a-z0-9]+/, "-", s)
  gsub(/^-+|-+$/, "", s)
  return s
}

/^##+ / { heading = $0; sub(/^#+ /, "", heading) }

/^```bash[[:space:]]*$/ { inblock = 1; n = 0; next }

/^```[[:space:]]*$/ && inblock {
  inblock = 0
  name = ""
  first = ""
  for (i = 1; i <= n; i++) {
    if (first == "" && line[i] !~ /^[[:space:]]*$/) first = line[i]
    if (match(line[i], /=== OK: .*===/)) {
      name = substr(line[i], RSTART + 7, RLENGTH - 11)
      sub(/ \(test=.*$/, "", name)
    }
  }
  if (name == "" || first ~ /^if \[/) next
  id = prefix "-" slug(name)
  if (id in seen) print "WARN: duplicate step name " id > "/dev/stderr"
  seen[id] = 1
  print ""
  print "# " heading
  print "step " id " << 'STEP_END'"
  for (i = 1; i <= n; i++) {
    l = line[i]
    if (l ~ /=== OK: / && l ~ /^echo / && l !~ /\$T/) continue
    if (l ~ /^\{ .*; \} &&$/) {
      sub(/ &&$/, "", l)
      print "if [ \"$RUN_TESTS\" = 1 ]; then"
      print "  " l
      print "fi"
      continue
    }
    if (l ~ /^\{ / && l !~ /\} &&$/) print "WARN: multi-line test in " id ": " l > "/dev/stderr"
    sub(/[[:space:]]*&&$/, "", l)
    print l
  }
  print "STEP_END"
  next
}

inblock { line[++n] = $0 }
