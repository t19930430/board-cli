#!/bin/bash
# lib/board-verify.sh・update-check.sh・rollback.sh・install.sh の試験（ネットワークには出ない）。
#   bash tests/update-scripts.test.sh
# 試験用の Ed25519 鍵で署名し、検証の共通処理は「公開鍵と curl の場所だけを差し替えた複製」を使う
# （配布物のスクリプト自体には差し替えの口を設けない）。最後に本物の鍵・本物の board で install.sh を通す。
set -euo pipefail
export LC_ALL=C
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'pkill -P $$ 2> /dev/null || true; rm -rf "$WORK"' EXIT
FAILS=0
check() { # 説明 期待する部分文字列 実際の出力
  if [[ "$3" == *"$2"* ]]; then echo "ok   $1"; else echo "FAIL $1"; echo "  期待: $2"; echo "  実際: $3"; FAILS=$((FAILS + 1)); fi
}
check_not() { # 説明 含まれてはならない部分文字列 実際の出力
  if [[ "$3" != *"$2"* ]]; then echo "ok   $1"; else echo "FAIL $1"; echo "  含まれてはならない: $2"; echo "  実際: $3"; FAILS=$((FAILS + 1)); fi
}
truthy() { # 説明 コマンド…
  local what="$1"; shift
  if "$@"; then echo "ok   $what"; else echo "FAIL $what"; FAILS=$((FAILS + 1)); fi
}
run() { # 出力と終了コードを OUT / CODE に入れる
  set +e; OUT="$("$@" 2>&1)"; CODE=$?; set -e
}

# --- 試験用の鍵・偽の取得先 ---------------------------------------------------
openssl genpkey -algorithm ed25519 -out "$WORK/key.pem" 2> /dev/null
TEST_PUB="$(openssl pkey -in "$WORK/key.pem" -pubout -outform DER | tail -c 32 | openssl base64 -A)"
openssl genpkey -algorithm ed25519 -out "$WORK/other.pem" 2> /dev/null
sign() { # 本文 [鍵]
  openssl pkeyutl -sign -inkey "${2:-$WORK/key.pem}" -rawin -in "$1" | openssl base64 -A
  echo
}

SRV="$WORK/srv"
mkdir -p "$SRV/files" "$SRV/redirect"
POLICY_KEY="raw.githubusercontent.com/t19930430/board-cli/master/update-policy.json"
serve() { # URL のホスト以降 内容のファイル
  mkdir -p "$(dirname "$SRV/files/$1")"
  cp "$2" "$SRV/files/$1"
}
redirect() { # URL のホスト以降 転送先 URL
  mkdir -p "$(dirname "$SRV/redirect/$1")"
  printf '%s' "$2" > "$SRV/redirect/$1"
}
publish_policy() { # 1行の JSON [鍵]
  printf '%s\n' "$1" > "$WORK/policy.json"
  sign "$WORK/policy.json" "${2:-}" > "$WORK/policy.json.sig"
  serve "$POLICY_KEY" "$WORK/policy.json"
  serve "$POLICY_KEY.sig" "$WORK/policy.json.sig"
}
offline() { rm -rf "$SRV/files" "$SRV/redirect"; mkdir -p "$SRV/files" "$SRV/redirect"; }

# 偽 curl: 引数を記録し、$SRV から返す。--write-out の形（"コード 転送先"）を真似る
mkdir -p "$WORK/bin"
cat > "$WORK/bin/curl" <<EOF
#!/bin/bash
echo "\$*" >> "$WORK/curl.log"
out=""; url=""
while [ \$# -gt 0 ]; do
  case "\$1" in
    --output) out="\$2"; shift 2 ;;
    --write-out|--max-time|--connect-timeout|--max-filesize|--proto) shift 2 ;;
    -*) shift ;;
    *) url="\$1"; shift ;;
  esac
done
key="\${url#https://}"
if [ -f "$SRV/redirect/\$key" ]; then : > "\$out"; printf '302 %s' "\$(cat "$SRV/redirect/\$key")"; exit 0; fi
if [ -f "$SRV/files/\$key" ]; then cp "$SRV/files/\$key" "\$out"; printf '200 '; exit 0; fi
echo "curl: (7) Failed to connect" >&2; exit 7
EOF
chmod +x "$WORK/bin/curl"
# PATH 上の curl は使われてはならない
mkdir -p "$WORK/pathbin"
printf '#!/bin/sh\necho "$*" >> "%s/path-curl.log"\nexit 7\n' "$WORK" > "$WORK/pathbin/curl"
chmod +x "$WORK/pathbin/curl"
export PATH="$WORK/pathbin:$PATH"

deploy() { # 配置先フォルダ: スクリプトと、公開鍵・curl の場所を差し替えた lib を置く
  mkdir -p "$1/lib"
  cp "$ROOT/update-check.sh" "$ROOT/rollback.sh" "$ROOT/install.sh" "$1/"
  sed -e "s|^BV_PUBKEY_B64=.*|BV_PUBKEY_B64=\"$TEST_PUB\"|" \
    -e "s|^BV_CURL_CANDIDATES=.*|BV_CURL_CANDIDATES=($WORK/bin/curl)|" \
    "$ROOT/lib/board-verify.sh" > "$1/lib/board-verify.sh"
  grep -q "$TEST_PUB" "$1/lib/board-verify.sh" || { echo "lib の差し替えに失敗しました" >&2; exit 1; }
}
PLATFORM="$(bash -c ". '$ROOT/lib/board-verify.sh'; bv_platform")"

# 偽の board（起動されたら印を残す）。$1 置き場所、$2 版、$3 "update" なら board update を持つ版
fake_board() {
  local help="board build"
  [ "${3:-}" = update ] && help="board update [check|apply --version X.Y.Z]"
  cat > "$1" <<EOF
#!/bin/sh
echo "\$*" >> "\$(dirname "\$0")/ran.log"
case "\$1" in
  --version) echo "board-cli $2" ;;
  --help) echo "$help" ;;
  update) echo "本体の update: \$*" ;;
esac
EOF
  chmod +x "$1"
}
# 署名つきの配布物一覧（1件）を作る。$1 出力先（.json）、$2 版、$3 実行ファイル、[$4 鍵]
manifest() {
  printf '{"version":"%s","assets":[{"target":"%s","name":"board-%s","sha256":"%s","size":%s}]}\n' \
    "$2" "$PLATFORM" "$PLATFORM" "$(sha256sum "$3" | cut -d' ' -f1)" "$(wc -c < "$3" | tr -d ' ')" > "$1"
  sign "$1" "${4:-}" > "$1.sig"
}
# 状態フォルダへ保存（1行目が署名、2行目以降が本文）
save_manifest() { # フォルダ 版 実行ファイル
  mkdir -p "$1/.board-update/releases"
  manifest "$WORK/m.json" "$2" "$3"
  { cat "$WORK/m.json.sig"; cat "$WORK/m.json"; } > "$1/.board-update/releases/$2.manifest"
}

# === 1. 共通処理の規則 ========================================================
LIB="$WORK/libtest"
deploy "$LIB"
libcall() { bash -c ". '$LIB/lib/board-verify.sh'; bv_init; $1" 2>&1; }
for ok in 0.1.0 0.10.0 1.0.0 999999999.0.0; do
  truthy "版 $ok を受け付ける" bash -c ". '$LIB/lib/board-verify.sh'; bv_version_ok $ok"
done
for bad in "" 0.1 0.1.0.1 01.0.0 0.1.0-rc1 x.y.z v0.1.0 "board-cli 0.1.0" " 0.1.0" 0..1 1000000000.0.0; do
  truthy "版 '$bad' を受け付けない（本体と同じ範囲）" bash -c ". '$LIB/lib/board-verify.sh'; ! bv_version_ok '$bad'"
done
truthy "0.10.0 は 0.9.9 より新しい" bash -c ". '$LIB/lib/board-verify.sh'; bv_version_gt 0.10.0 0.9.9"
for ok in "https://$POLICY_KEY" "https://release-assets.githubusercontent.com/x?sp=r" "https://objects.githubusercontent.com:443/x" "https://GitHub.com/x"; do
  truthy "取得先 $ok を許す" bash -c ". '$LIB/lib/board-verify.sh'; bv_check_host '$ok' 2> /dev/null"
done
for bad in http://github.com/x https://evil.example/x https://github.com.evil.example/x https://github.com@evil.example/x https://user@github.com/x https://github.com:8443/x ftp://github.com/x; do
  truthy "取得先 $bad を許さない" bash -c ". '$LIB/lib/board-verify.sh'; ! bv_check_host '$bad' 2> /dev/null"
done
printf 'BODY\n' > "$WORK/asset"
serve "release-assets.githubusercontent.com/asset" "$WORK/asset"
redirect "github.com/good" "https://release-assets.githubusercontent.com/asset"
redirect "github.com/bad" "https://evil.example/asset"
redirect "github.com/http" "http://github.com/asset"
redirect "github.com/loop" "https://github.com/loop"
check "許可したホストへの転送は1回ずつ確かめて進む" "BODY" "$(libcall "bv_fetch https://github.com/good 100 \$BV_TMP/o && cat \$BV_TMP/o")"
check "許可していないホストへは転送しない" "許可していない取得先です: https://evil.example/asset" "$(libcall "bv_fetch https://github.com/bad 100 \$BV_TMP/o")"
check "HTTP への転送はしない" "HTTPS 以外" "$(libcall "bv_fetch https://github.com/http 100 \$BV_TMP/o")"
check "転送の繰り返しは打ち切る" "転送が多すぎます" "$(libcall "bv_fetch https://github.com/loop 100 \$BV_TMP/o")"
check "大きすぎるデータは使わない" "大きすぎます" "$(libcall "bv_fetch https://github.com/good 2 \$BV_TMP/o")"
check "curl は --proto =https で呼ぶ" "--proto =https" "$(cat "$WORK/curl.log")"
check_not "リダイレクトを curl に任せない" "--location" "$(cat "$WORK/curl.log")"
check_not "~/.curlrc を読まない（-q が先頭）" "BADORDER" "$(grep -v '^-q ' "$WORK/curl.log" | sed 's/^/BADORDER /' || true)"
offline

# === 2. update-check.sh（board update を持たない旧版の経路） =======================
OLD="$WORK/old"
deploy "$OLD"
fake_board "$OLD/board" 0.1.0
publish_policy '{"serial":5,"releases":["0.1.0","0.2.0"],"min_supported":"0.1.0","revoked":[{"version":"0.1.0","reason":"価格の確認日を検査しない"}]}'
run env BOARD_REPO=attacker/x "$OLD/update-check.sh"
check "旧版にも撤回を反映する" "状態: 撤回済み（価格の確認日を検査しない）" "$OUT"
check "旧版向けの更新手順を案内する" "提案: 0.2.0 へ更新できます。この版には board update がないため" "$OUT"
check "撤回済みの旧版は生成に使わないよう警告する" "生成に使わず" "$OUT"
check "最新を確認できたら終了コード0" "0" "$CODE"
check "取得元は環境変数で変わらない" "https://$POLICY_KEY" "$(tail -1 "$WORK/curl.log")"
check_not "GitHub API は使わない" "api.github.com" "$(cat "$WORK/curl.log")"
truthy "検証した更新情報を保存する" test -f "$OLD/.board-update/verified-policy"
truthy "PATH 上の curl は使わない" test ! -e "$WORK/path-curl.log"

offline
run "$OLD/update-check.sh"
check "通信断でも保存済みの撤回を適用する" "状態: 撤回済み（価格の確認日を検査しない）" "$OUT"
check "通信断では何を使ったかを示す" "前回検証した更新情報（通し番号 5）を使います" "$OUT"
check "通信断では終了コード1" "1" "$CODE"

publish_policy '{"serial":9,"releases":["0.1.0"],"min_supported":"0.1.0","revoked":[]}' "$WORK/other.pem"
run "$OLD/update-check.sh"
check "署名が合わない更新情報は使わない" "署名を検証できませんでした" "$OUT"
check "署名が合わないときも保存済みの撤回を適用する" "状態: 撤回済み" "$OUT"

publish_policy '{"serial":4,"releases":["0.1.0"],"min_supported":"0.1.0","revoked":[]}'
run "$OLD/update-check.sh"
check "古い通し番号への巻き戻しは使わない" "確認済みの番号 5 より古いため使いません" "$OUT"
check "巻き戻しを拒んでも撤回を適用する" "状態: 撤回済み" "$OUT"

printf '{\n"serial":10,"releases":["0.1.0"],"min_supported":"0.1.0","revoked":[]}\n' > "$WORK/pretty.json"
sign "$WORK/pretty.json" > "$WORK/pretty.json.sig"
serve "$POLICY_KEY" "$WORK/pretty.json"; serve "$POLICY_KEY.sig" "$WORK/pretty.json.sig"
run "$OLD/update-check.sh"
check "正規形でない更新情報は使わない" "正規形ではありません" "$OUT"

publish_policy '{"serial":6,"releases":["0.1.0","0.2.0"],"min_supported":"0.1.0","revoked":[]}'
run "$OLD/update-check.sh"
check "新しい通し番号で撤回が解かれたら使える" "状態: 使用できます" "$OUT"
check "新しい通し番号の更新情報を保存する" '"serial":6' "$(cat "$OLD/.board-update/verified-policy")"
run "$OLD/update-check.sh" --auto
check "旧版では自動適用しない" "自動適用: 完全性を確認できないため行いません" "$OUT"

rm -rf "$OLD/.board-update"
offline
run "$OLD/update-check.sh"
check "検証済みの情報がどこにもなければ警告する" "更新情報を確認できませんでした" "$OUT"
check "その場合は終了コード1" "1" "$CODE"

printf '{"serial":7,"releases":["0.1.0","0.2.0"],"min_supported":"0.2.0","revoked":[]}\n' > "$OLD/update-policy.json"
sign "$OLD/update-policy.json" > "$OLD/update-policy.json.sig"
run "$OLD/update-check.sh"
check "同梱の更新情報で最低対応版を確かめる" "状態: 最低対応版 0.2.0 未満" "$OUT"
check "同梱の更新情報を使ったことを示す" "配布物に同梱の更新情報（通し番号 7）" "$OUT"
publish_policy '{"serial":6,"releases":["0.1.0"],"min_supported":"0.1.0","revoked":[]}'
run "$OLD/update-check.sh"
check "同梱の通し番号より古い更新情報は使わない" "確認済みの番号 7 より古い" "$OUT"
rm -f "$OLD/update-policy.json" "$OLD/update-policy.json.sig"

fake_board "$OLD/board" 0.9.0
publish_policy '{"serial":8,"releases":["0.9.0","0.10.0"],"min_supported":"0.1.0","revoked":[]}'
run "$OLD/update-check.sh"
check "0.10.0 は 0.9.0 より新しい（数値で比較）" "提案: 0.10.0 へ更新できます" "$OUT"
fake_board "$OLD/board" 0.10.0
run "$OLD/update-check.sh"
check "最新なら提案しない" "提案: なし（最新です）" "$OUT"
for shown in v0.1.0 01.0.0 0.1.0-rc1; do
  fake_board "$OLD/board" "$shown"
  run "$OLD/update-check.sh"
  check "版表示 $shown は受け付けない" "現在の版を読めませんでした" "$OUT"
done
run "$OLD/update-check.sh" --bogus
check "未知の引数は使い方を出す" "使い方:" "$OUT"; check "未知の引数は終了コード2" "2" "$CODE"
run "$OLD/update-check.sh" --auto extra
check "余分な引数も使い方を出す" "使い方:" "$OUT"

NEWB="$WORK/newb"
deploy "$NEWB"
fake_board "$NEWB/board" 0.2.0 update
manifest "$NEWB/board-manifest.json" 0.2.0 "$NEWB/board"
check "board update を持つ版は本体に任せる" "本体の update: update check" "$("$NEWB/update-check.sh" 2>&1)"
check "--auto は board update auto に任せる" "本体の update: update auto" "$("$NEWB/update-check.sh" --auto 2>&1)"

# === 3. install.sh（初回配布の実行前検証） =========================================
INS="$WORK/ins"
reset_install() {
  rm -rf "$INS"
  deploy "$INS"
  fake_board "$INS/board" 0.2.0 update
  manifest "$INS/board-manifest.json" 0.2.0 "$INS/board"
}
reset_install
run "$INS/install.sh" --consent no
check "検証を通れば記録に進む" "本体の update: update consent --if-unanswered no" "$OUT"
check "検証の結果を示す" "検証しました: board 0.2.0（$PLATFORM" "$OUT"
truthy "配布物一覧を状態フォルダへ保存する" test -f "$INS/.board-update/releases/0.2.0.manifest"
check "保存した配布物一覧は1行目が署名" "$(cat "$INS/board-manifest.json.sig")" "$(head -1 "$INS/.board-update/releases/0.2.0.manifest")"
run "$INS/install.sh"
check "引数なしは対話の確認に任せる" "本体の update: update consent" "$OUT"

reset_install
sed -i 's/board-cli 0.2.0/board-cli 0.2.9/' "$INS/board"
run "$INS/install.sh" --consent yes
check "同じ大きさで改変された board は止める" "SHA-256が配布物一覧と一致しません" "$OUT"
truthy "同じ大きさで改変された board は起動しない" test ! -e "$INS/ran.log"
reset_install
printf '\n# tampered\n' >> "$INS/board"
run "$INS/install.sh" --consent yes
check "大きさの違う board は止める" "大きさが配布物一覧と一致しません" "$OUT"
check "改変された board は止める（終了コード1）" "1" "$CODE"
truthy "改変された board は一度も起動しない" test ! -e "$INS/ran.log"

reset_install
manifest "$INS/board-manifest.json" 0.2.0 "$INS/board" "$WORK/other.pem"
run "$INS/install.sh" --consent yes
check "別の鍵で署名された配布物一覧は使わない" "署名を検証できませんでした" "$OUT"
truthy "署名が合わないときは board を起動しない" test ! -e "$INS/ran.log"

reset_install
rm -f "$INS/board-manifest.json.sig"
run "$INS/install.sh" --consent yes
check "配布物一覧がなければ実行しない" "board を検証できません。実行せずに止めます" "$OUT"
truthy "配布物一覧がなければ board を起動しない" test ! -e "$INS/ran.log"

reset_install
printf '{"version":"0.2.0","assets":[{"target":"zz_arch-zz_os","name":"board-zz","sha256":"%s","size":10}]}\n' "$(printf 'a%.0s' {1..64})" > "$INS/board-manifest.json"
sign "$INS/board-manifest.json" > "$INS/board-manifest.json.sig"
run "$INS/install.sh" --consent yes
check "この環境向けの配布物がなければ止める" "この環境（$PLATFORM）向けの配布物がありません" "$OUT"

reset_install
manifest "$INS/board-manifest.json" 0.2.1 "$INS/board"
run "$INS/install.sh" --consent yes
check "版表示が配布物一覧と違えば止める" "配布物一覧の版 0.2.1 と一致しません" "$OUT"
check_not "版表示が違えば同意を記録しない" "update consent" "$(cat "$INS/ran.log")"
run "$INS/install.sh" --consent maybe
check "--consent の値が不正なら止める" "yes か no" "$OUT"

# === 4. rollback.sh（故障版を実行しない・戻し先の検証・排他・復旧） =====================
RB="$WORK/rb"
reset_rollback() {
  rm -rf "$RB"
  deploy "$RB"
  fake_board "$RB/good-0.2.0" 0.2.0 update
  fake_board "$RB/good-0.2.1" 0.2.1 update
  save_manifest "$RB" 0.2.0 "$RB/good-0.2.0"
  save_manifest "$RB" 0.2.1 "$RB/good-0.2.1"
  cp "$RB/good-0.2.1" "$RB/board"
  cp "$RB/good-0.2.0" "$RB/board.prev"
  publish_policy '{"serial":3,"releases":["0.2.0","0.2.1"],"min_supported":"0.2.0","revoked":[]}'
}
reset_rollback
run "$RB/rollback.sh"
check "直前の版へ戻す（版は照合で決める）" "直前の版へ戻しました: 0.2.1 → 0.2.0" "$OUT"
truthy "戻した後の本体は 0.2.0" cmp -s "$RB/board" "$RB/good-0.2.0"
truthy "戻す前の版は board.prev に残る" cmp -s "$RB/board.prev" "$RB/good-0.2.1"
truthy "どちらの実行ファイルも起動しない" test ! -e "$RB/ran.log"
HOLD="$(cat "$RB/.board-update/auto-hold.json")"
check "自動適用の保留を本体と同じ形で記録する" '"skip_through": "0.2.1"' "$HOLD"
truthy "保留の記録は JSON として読める" python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); assert set(d)=={"skip_through","set_at","set_by"}' "$RB/.board-update/auto-hold.json"
check "保留の内容を案内する" "0.2.1 以下の修正版は自動適用しません" "$OUT"
offline
run "$RB/rollback.sh"
check "通信断でも保存済みの更新情報で確かめて戻せる" "直前の版へ戻しました: 0.2.0 → 0.2.1" "$OUT"
check "通信断のときはその旨を警告する" "前回検証した更新情報（通し番号 3）" "$OUT"
truthy "作業用ファイルは残らない" bash -c "! ls -A '$RB' | grep -q '^\.board-tmp'"

reset_rollback
printf '#!/bin/sh\necho "$*" >> "$(dirname "$0")/ran.log"\nsleep 1000\n' > "$RB/board"
chmod +x "$RB/board"
run timeout 20 "$RB/rollback.sh"
check "起動すると止まらない本体からも戻せる" "直前の版へ戻しました: 不明 → 0.2.0" "$OUT"
truthy "止まらない本体は起動しない" test ! -e "$RB/ran.log"
check "版の分からない本体から戻したら自動適用を止める" '"skip_through": null' "$(cat "$RB/.board-update/auto-hold.json")"

reset_rollback
printf '#!/bin/sh\necho evil\n' > "$RB/board.prev"
run "$RB/rollback.sh"
check "一覧にない（改変された）直前の版へは戻さない" "どれとも一致しないため戻しません" "$OUT"
truthy "戻さなかったときは本体が元のまま" cmp -s "$RB/board" "$RB/good-0.2.1"

reset_rollback
rm -f "$RB/.board-update/releases/0.2.0.manifest"
fake_board "$RB/forged" 0.2.0 update
cp "$RB/forged" "$RB/board.prev"
manifest "$WORK/forged.json" 0.2.0 "$RB/board.prev" "$WORK/other.pem"
{ cat "$WORK/forged.json.sig"; cat "$WORK/forged.json"; } > "$RB/.board-update/releases/0.2.0.manifest"
run "$RB/rollback.sh"
check "別の鍵で署名された一覧は戻し先の根拠にしない" "どれとも一致しないため戻しません" "$OUT"

reset_rollback
publish_policy '{"serial":4,"releases":["0.2.0","0.2.1"],"min_supported":"0.2.0","revoked":[{"version":"0.2.0","reason":"壊れる"}]}'
run "$RB/rollback.sh"
check "撤回済みの版へは戻さない" "直前の版 0.2.0 は撤回済み（壊れる）のため戻しません" "$OUT"
check "撤回で戻せないときも次の手順を案内する" "提案:" "$OUT"
truthy "撤回で戻さなかったときは本体が元のまま" cmp -s "$RB/board" "$RB/good-0.2.1"

reset_rollback
publish_policy '{"serial":5,"releases":["0.2.0","0.2.1"],"min_supported":"0.2.1","revoked":[]}'
run "$RB/rollback.sh"
check "最低対応版未満の版へは戻さない" "最低対応版 0.2.1 より古いため戻しません" "$OUT"

reset_rollback
offline
run "$RB/rollback.sh"
check "更新情報がどこにもなければ戻さない" "撤回状態を確かめられません" "$OUT"

reset_rollback
rm -f "$RB/board.prev"
run "$RB/rollback.sh"
check "直前の版がなければ知らせる" "直前の版" "$OUT"; check "直前の版がなければ終了コード1" "1" "$CODE"
ln -s "$RB/good-0.2.0" "$RB/board.prev"
run "$RB/rollback.sh"
check "シンボリックリンクの直前の版は使わない" "通常のファイルではない" "$OUT"

reset_rollback
rm -f "$RB/board"
run "$RB/rollback.sh"
check "本体がなくても直前の版から復旧する" "本体がなかったため、直前の版 0.2.0 から復旧しました" "$OUT"
truthy "復旧した本体は 0.2.0" cmp -s "$RB/board" "$RB/good-0.2.0"

reset_rollback
/usr/bin/flock "$RB/.board-update/lock" sleep 30 &
LOCKER=$!
for _ in $(seq 50); do /usr/bin/flock -n "$RB/.board-update/lock" true 2> /dev/null || break; sleep 0.1; done
run "$RB/rollback.sh"
check "本体の更新・ロールバックと排他する" "他の更新・自動適用・ロールバックが実行中です" "$OUT"
truthy "排他で止まったときは本体が元のまま" cmp -s "$RB/board" "$RB/good-0.2.1"
kill "$LOCKER" 2> /dev/null || true
wait "$LOCKER" 2> /dev/null || true

# 入れ替えの途中で失敗したら元の状態へ戻す（退避した本体を board.prev へ移す mv を1回だけ失敗させる）
reset_rollback
mkdir -p "$WORK/failbin"
cat > "$WORK/failbin/mv" <<EOF
#!/bin/bash
if [[ "\${2:-}" == *.board-tmp-rollback-* && "\${3:-}" == *board.prev && ! -e "$WORK/mvcount" ]]; then
  touch "$WORK/mvcount"; echo "mv: injected" >&2; exit 1
fi
exec /bin/mv "\$@"
EOF
chmod +x "$WORK/failbin/mv"
rm -f "$WORK/mvcount"
run env PATH="$WORK/failbin:$PATH" "$RB/rollback.sh"
check "入れ替え途中の失敗では元の状態へ戻す" "元の状態に戻しました" "$OUT"
truthy "失敗後の本体は元のまま" cmp -s "$RB/board" "$RB/good-0.2.1"
truthy "失敗後の直前の版も元のまま" cmp -s "$RB/board.prev" "$RB/good-0.2.0"
truthy "失敗後に作業用ファイルは残らない" bash -c "! ls -A '$RB' | grep -q '^\.board-tmp'"

# === 5. 本物の鍵・本物の board で install.sh を通す（ネットワークには出ない） ===============
REAL="$WORK/real"
mkdir -p "$REAL/lib"
cp "$ROOT/board" "$ROOT/board-manifest.json" "$ROOT/board-manifest.json.sig" "$ROOT/update-policy.json" \
  "$ROOT/update-policy.json.sig" "$ROOT/install.sh" "$ROOT/update-check.sh" "$ROOT/rollback.sh" "$REAL/"
cp "$ROOT/lib/board-verify.sh" "$REAL/lib/"
if [ "$PLATFORM" = x86_64-linux ]; then
  run "$REAL/install.sh" --consent no
  check "配布物の board は本物の署名で検証を通る" "検証しました: board" "$OUT"
  check "配布物の board に同意を記録する" "同意なし" "$OUT"
  run "$REAL/install.sh" --consent yes
  check "現行の範囲で回答済みなら上書きしない" "回答済み: 同意なし" "$OUT"
  check "同梱の更新情報は正規形で、本物の署名が合う" "" "$("$REAL/board" release-lint policy "$REAL/update-policy.json" "$REAL/update-policy.json.sig" 2>&1 > /dev/null)"
  check "同梱の配布物一覧は正規形で、本物の署名が合う" "" "$("$REAL/board" release-lint manifest "$REAL/board-manifest.json" "$REAL/board-manifest.json.sig" 2>&1 > /dev/null)"
  check "同梱の更新情報は本体の版を公開済みとして含む" "\"$("$REAL/board" --version | cut -d' ' -f2)\"" "$(cat "$REAL/update-policy.json")"
else
  echo "skip 本物の board の検証（この環境 $PLATFORM 向けの配布物ではないため）"
fi

echo
if [ "$FAILS" -eq 0 ]; then echo "全件成功"; else echo "失敗: $FAILS 件"; exit 1; fi
