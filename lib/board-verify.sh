# shellcheck shell=bash
# install.sh / rollback.sh / update-check.sh が読み込む検証の共通処理。
# board 本体（src/update.rs）と同じ規則で、署名つきの更新情報と配布物一覧を確かめる。
# board 本体を起動せずに使える（壊れた版・未検証の版を実行しないため）。
#
# - 取得元は固定。curl と openssl は PATH を引かず、下の一覧の順に探す。
# - リダイレクトは curl に任せず1回ずつ確かめ、許可したホスト以外へは進まない。
# - 署名は Ed25519（公開鍵は下に固定。本体の PUBLIC_KEY と同じ）。OpenSSL 3 以降が必要。
# - 更新情報・配布物一覧は release-sign.sh が作る1行の正規形だけを受け付ける。
# - 版は X.Y.Z だけ（各数値は先頭0なし・9桁まで）。v つきや4つ以上の区切りは受け付けない。

BV_PUBKEY_B64="qxCG+NqNUmYzYWLVw0p3HsSDrbTIGMFjvFh4lpxjUHs="
BV_CURL_CANDIDATES=(/usr/bin/curl /bin/curl /usr/local/bin/curl)
BV_OPENSSL_CANDIDATES=(/usr/bin/openssl /bin/openssl /usr/local/bin/openssl /opt/homebrew/bin/openssl)
BV_POLICY_URL="https://raw.githubusercontent.com/t19930430/board-cli/master/update-policy.json"
BV_ALLOWED_HOSTS=(github.com raw.githubusercontent.com release-assets.githubusercontent.com objects.githubusercontent.com)
BV_MAX_REDIRECTS=5
BV_MAX_POLICY_BYTES=65536
BV_MAX_BINARY_BYTES=67108864
BV_MAX_SERIAL=4294967295
BV_MAX_SECONDS=20

BV_N='(0|[1-9][0-9]{0,8})'
BV_V="$BV_N\\.$BV_N\\.$BV_N"
BV_STR='"([^"\\]|\\.)*"'
BV_REVOKED_ITEM="[{]\"version\":\"$BV_V\",\"reason\":$BV_STR[}]"
BV_POLICY_RE="^[{]\"serial\":[1-9][0-9]{0,9},\"releases\":[[]\"$BV_V\"(,\"$BV_V\")*[]],\"min_supported\":\"$BV_V\",\"revoked\":[[]($BV_REVOKED_ITEM(,$BV_REVOKED_ITEM)*)?[]][}]$"
BV_ASSET="[{]\"target\":\"[a-z0-9_]+-[a-z0-9_]+\",\"name\":\"[A-Za-z0-9_-][A-Za-z0-9_.-]*\",\"sha256\":\"[0-9a-f]{64}\",\"size\":[1-9][0-9]{0,8}[}]"
BV_MANIFEST_RE="^[{]\"version\":\"$BV_V\",\"assets\":[[]$BV_ASSET(,$BV_ASSET)*[]][}]$"

bv_die() { echo "$*" >&2; exit 1; }

# 作業用フォルダを作り、終了時に消す。各スクリプトの最初に1回呼ぶ。
bv_init() {
  export LC_ALL=C
  BV_TMP="$(mktemp -d)"
  trap 'rm -rf "$BV_TMP"' EXIT
}

# 版表記が X.Y.Z か（本体の Version::parse と同じ範囲）。
bv_version_ok() { [[ "$1" =~ ^$BV_V$ ]]; }

# $1 > $2 なら真（どちらも bv_version_ok を通ったもの）。
bv_version_gt() {
  local IFS=.
  local -a a b
  read -r -a a <<< "$1"
  read -r -a b <<< "$2"
  local i
  for i in 0 1 2; do
    if ((10#${a[i]} > 10#${b[i]})); then return 0; fi
    if ((10#${a[i]} < 10#${b[i]})); then return 1; fi
  done
  return 1
}

# `<arch>-<os>`（本体の host_platform と同じ表記）。
bv_platform() {
  local arch os
  case "$(uname -m)" in
    x86_64|amd64) arch=x86_64 ;;
    aarch64|arm64) arch=aarch64 ;;
    *) arch="$(uname -m | tr 'A-Z' 'a-z')" ;;
  esac
  case "$(uname -s)" in
    Linux) os=linux ;;
    Darwin) os=macos ;;
    *) os="$(uname -s | tr 'A-Z' 'a-z')" ;;
  esac
  echo "$arch-$os"
}

bv_find() { # 候補…
  local path
  for path in "$@"; do
    if [ -f "$path" ] && [ -x "$path" ]; then echo "$path"; return 0; fi
  done
  return 1
}

bv_sha256() {
  if command -v sha256sum > /dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

bv_size() { wc -c < "$1" | tr -d ' '; }

bv_utc_now() { date -u +%Y-%m-%dT%H:%M:%SZ; }

# 署名を確かめる。$1 本文ファイル、$2 署名（base64 1行）のファイル。
bv_verify() {
  local openssl
  openssl="$(bv_find "${BV_OPENSSL_CANDIDATES[@]}")" || {
    echo "openssl が見つからないため署名を確かめられません（${BV_OPENSSL_CANDIDATES[*]} を探しました）" >&2
    return 1
  }
  printf -- '-----BEGIN PUBLIC KEY-----\nMCowBQYDK2VwAyEA%s\n-----END PUBLIC KEY-----\n' "$BV_PUBKEY_B64" > "$BV_TMP/key.pem"
  rm -f "$BV_TMP/sig.bin"
  tr -d ' \r\n' < "$2" | "$openssl" base64 -d -A > "$BV_TMP/sig.bin" 2> /dev/null || true
  if [ ! -s "$BV_TMP/sig.bin" ] || [ "$(bv_size "$BV_TMP/sig.bin")" -ne 64 ]; then
    echo "署名が読めません: $2" >&2
    return 1
  fi
  "$openssl" pkeyutl -verify -pubin -inkey "$BV_TMP/key.pem" -rawin -in "$1" -sigfile "$BV_TMP/sig.bin" > /dev/null 2>&1 || {
    echo "署名を検証できませんでした: $1" >&2
    return 1
  }
}

# 1行の正規形（改行1つで終わる）を BV_LINE に読む。
bv_read_line() {
  local size
  size="$(bv_size "$1")"
  [ "$size" -gt 0 ] && [ "$size" -le "$BV_MAX_POLICY_BYTES" ] || return 1
  [ "$(wc -l < "$1" | tr -d ' ')" -eq 1 ] || return 1
  IFS= read -r BV_LINE < "$1" || return 1
  [ "$((${#BV_LINE} + 1))" -eq "$size" ]
}

# --- 取得 -----------------------------------------------------------------

# HTTPS で、許可したホスト（ポート指定なし、または 443）だけを通す。
bv_check_host() {
  local url="$1" rest authority host allowed
  case "$url" in
    https://*) ;;
    *) echo "HTTPS 以外の取得先は使いません: $url" >&2; return 1 ;;
  esac
  rest="${url#https://}"
  authority="${rest%%[/?#]*}"
  host="${authority%:443}"
  host="$(printf '%s' "$host" | tr 'A-Z' 'a-z')"
  if [[ "$authority" != *@* && "$host" != *:* ]]; then
    for allowed in "${BV_ALLOWED_HOSTS[@]}"; do
      [ "$host" = "$allowed" ] && return 0
    done
  fi
  echo "許可していない取得先です: $url" >&2
  return 1
}

# $1 URL、$2 上限バイト、$3 保存先。
bv_fetch() {
  local url="$1" max="$2" out="$3" curl meta code location i
  curl="$(bv_find "${BV_CURL_CANDIDATES[@]}")" || {
    echo "curl が見つかりません（${BV_CURL_CANDIDATES[*]} を探しました）" >&2
    return 1
  }
  for ((i = 0; i <= BV_MAX_REDIRECTS; i++)); do
    bv_check_host "$url" || return 1
    rm -f "$out"
    meta="$("$curl" -q --silent --show-error --fail --proto =https --connect-timeout 3 \
      --max-time "$BV_MAX_SECONDS" --max-filesize "$max" --output "$out" \
      --write-out '%{http_code} %{redirect_url}' "$url" < /dev/null)" || {
      echo "取得に失敗しました: $url" >&2
      return 1
    }
    code="${meta%% *}"
    location=""
    [[ "$meta" == *" "* ]] && location="${meta#* }"
    case "$code" in
      200)
        [ -f "$out" ] || : > "$out"
        if [ "$(bv_size "$out")" -gt "$max" ]; then
          echo "取得したデータが大きすぎます: $url" >&2
          return 1
        fi
        return 0
        ;;
      301|302|303|307|308)
        [ -n "$location" ] || { echo "取得に失敗しました: $url（HTTP $code）" >&2; return 1; }
        url="$location"
        ;;
      *) echo "取得に失敗しました: $url（HTTP $code）" >&2; return 1 ;;
    esac
  done
  echo "転送が多すぎます: $url" >&2
  return 1
}

# --- 更新情報 ---------------------------------------------------------------

# 署名済みの本文を解析して BV_SERIAL / BV_RELEASES / BV_MIN / BV_REVOKED_V / BV_REVOKED_R に入れる。
bv_parse_policy() {
  local line item list sorted
  bv_read_line "$1" || { echo "更新情報の形が正規形ではありません: $1" >&2; return 1; }
  line="$BV_LINE"
  [[ "$line" =~ $BV_POLICY_RE ]] || { echo "更新情報を解析できませんでした: $1" >&2; return 1; }
  [[ "$line" =~ ^[{]\"serial\":([0-9]+), ]]
  BV_SERIAL="${BASH_REMATCH[1]}"
  ((BV_SERIAL <= BV_MAX_SERIAL)) || { echo "更新情報の通し番号が範囲外です: $BV_SERIAL" >&2; return 1; }
  [[ "$line" =~ \"releases\":[[]([^]]*)[]] ]]
  list="${BASH_REMATCH[1]//\"/}"
  IFS=, read -r -a BV_RELEASES <<< "$list"
  [[ "$line" =~ \"min_supported\":\"([0-9.]+)\" ]]
  BV_MIN="${BASH_REMATCH[1]}"
  BV_REVOKED_V=()
  BV_REVOKED_R=()
  while IFS= read -r item; do
    [ -n "$item" ] || continue
    [[ "$item" =~ ^[{]\"version\":\"([0-9.]+)\",\"reason\":\"(.*)\"[}]$ ]] || return 1
    local version="${BASH_REMATCH[1]}" reason="${BASH_REMATCH[2]}"
    if [[ "$reason" =~ ^[[:space:]]*$ ]]; then
      echo "撤回の理由が空です: $version" >&2
      return 1
    fi
    BV_REVOKED_V+=("$version")
    BV_REVOKED_R+=("$reason")
  done < <(printf '%s\n' "$line" | grep -oE "$BV_REVOKED_ITEM" || true)
  sorted="$(printf '%s\n' "${BV_RELEASES[@]}" | sort | uniq -d)"
  [ -z "$sorted" ] || { echo "更新情報の releases に同じ版が重複しています" >&2; return 1; }
  if ((${#BV_REVOKED_V[@]} > 0)); then
    sorted="$(printf '%s\n' "${BV_REVOKED_V[@]}" | sort | uniq -d)"
    [ -z "$sorted" ] || { echo "更新情報の revoked に同じ版が重複しています" >&2; return 1; }
  fi
}

# 署名を確かめてから解析する。$1 本文、$2 署名。
bv_load_policy() { bv_verify "$1" "$2" && bv_parse_policy "$1"; }

# 状態フォルダの保存形式（1行目が署名、2行目以降が本文）を分ける。$1 保存ファイル、$2 出力の接頭辞。
bv_split_saved() {
  [ -f "$1" ] && [ ! -L "$1" ] || return 1
  head -n 1 "$1" > "$2.sig"
  tail -n +2 "$1" > "$2.body"
}

# 版の状態を BV_STANDING（supported / revoked / below）と BV_DETAIL（理由・最低対応版）に入れる。
bv_standing() {
  local i
  for i in "${!BV_REVOKED_V[@]}"; do
    if [ "${BV_REVOKED_V[i]}" = "$1" ]; then
      BV_STANDING=revoked
      BV_DETAIL="${BV_REVOKED_R[i]}"
      return 0
    fi
  done
  if bv_version_gt "$BV_MIN" "$1"; then
    BV_STANDING=below
    BV_DETAIL="$BV_MIN"
    return 0
  fi
  BV_STANDING=supported
  BV_DETAIL=""
}

bv_usable() { bv_standing "$1"; [ "$BV_STANDING" = supported ]; }

# 使える版のうち最も新しいもの（なければ空）。
bv_latest() {
  local best="" v
  for v in "${BV_RELEASES[@]}"; do
    bv_usable "$v" || continue
    if [ -z "$best" ] || bv_version_gt "$v" "$best"; then best="$v"; fi
  done
  echo "$best"
}

# 手元の検証済みの更新情報（保存済みと同梱）のうち通し番号が最大のものを読み込む。
# 成功すると BV_SOURCE に「前回検証した更新情報」か「配布物に同梱の更新情報」が入る。
# $1 状態フォルダ、$2 配布フォルダ。
bv_known_policy() {
  local state="$1" dir="$2" saved="" bundled=""
  if bv_split_saved "$state/verified-policy" "$BV_TMP/saved" \
    && bv_load_policy "$BV_TMP/saved.body" "$BV_TMP/saved.sig" 2> /dev/null; then
    saved="$BV_SERIAL"
  fi
  if [ -f "$dir/update-policy.json" ] && [ -f "$dir/update-policy.json.sig" ] \
    && bv_load_policy "$dir/update-policy.json" "$dir/update-policy.json.sig" 2> /dev/null; then
    bundled="$BV_SERIAL"
  fi
  if [ -n "$bundled" ] && { [ -z "$saved" ] || ((bundled > saved)); }; then
    BV_SOURCE="配布物に同梱の更新情報"
    return 0
  fi
  if [ -n "$saved" ]; then
    bv_load_policy "$BV_TMP/saved.body" "$BV_TMP/saved.sig"
    BV_SOURCE="前回検証した更新情報"
    return 0
  fi
  return 1
}

# 最新の更新情報を取得・検証する。手元で確認済みの番号より古ければ使わない（巻き戻し対策）。
# 保存済みより新しければ状態フォルダへ原子的に保存する。$1 状態フォルダ、$2 配布フォルダ。
bv_fresh_policy() {
  local state="$1" dir="$2" floor=0 saved=0 legacy
  bv_fetch "$BV_POLICY_URL" "$BV_MAX_POLICY_BYTES" "$BV_TMP/fresh.body" || return 1
  bv_fetch "$BV_POLICY_URL.sig" "$BV_MAX_POLICY_BYTES" "$BV_TMP/fresh.sig" || return 1
  bv_verify "$BV_TMP/fresh.body" "$BV_TMP/fresh.sig" || return 1
  if bv_known_policy "$state" "$dir" 2> /dev/null; then floor="$BV_SERIAL"; fi
  if bv_split_saved "$state/verified-policy" "$BV_TMP/saved" \
    && bv_load_policy "$BV_TMP/saved.body" "$BV_TMP/saved.sig" 2> /dev/null; then
    saved="$BV_SERIAL"
  fi
  legacy=""
  if [ -f "$state/policy-serial" ]; then legacy="$(tr -d ' \n' < "$state/policy-serial")"; fi
  if [[ "$legacy" =~ ^[0-9]{1,10}$ ]] && ((10#$legacy > floor)); then floor=$((10#$legacy)); fi
  bv_parse_policy "$BV_TMP/fresh.body" || return 1
  if ((BV_SERIAL < floor)); then
    echo "受け取った更新情報（通し番号 $BV_SERIAL）が確認済みの番号 $floor より古いため使いません" >&2
    return 1
  fi
  if ((BV_SERIAL > saved)); then
    if ! { mkdir -p "$state" \
      && { tr -d '\r\n' < "$BV_TMP/fresh.sig"; echo; cat "$BV_TMP/fresh.body"; } > "$state/.board-tmp-policy-$$" \
      && mv -f "$state/.board-tmp-policy-$$" "$state/verified-policy"; }; then
      rm -f "$state/.board-tmp-policy-$$"
      echo "警告: 確認した更新情報を保存できませんでした" >&2
    fi
  fi
}

# 最新を取れればそれを、取れなければ手元の検証済みのものを使う。
# 手元のものを使ったときは BV_NOTE に理由を入れる（最新なら空）。
bv_effective_policy() {
  local err
  BV_NOTE=""
  if err="$(bv_fresh_policy "$1" "$2" 2>&1 > /dev/null)"; then
    [ -z "$err" ] || printf '%s\n' "$err" >&2
    bv_parse_policy "$BV_TMP/fresh.body"
    return 0
  fi
  err="$(printf '%s' "$err" | grep -v '^警告' | head -n 1)"
  if bv_known_policy "$1" "$2" 2> /dev/null; then
    BV_NOTE="最新の更新情報を確認できませんでした（$err）。$BV_SOURCE（通し番号 $BV_SERIAL）を使います"
    return 0
  fi
  BV_NOTE="$err"
  return 1
}

# --- 配布物一覧 -------------------------------------------------------------

# 署名済みの配布物一覧を解析し、$3 の対象環境の配布物を BV_M_VERSION / BV_M_NAME / BV_M_SHA / BV_M_SIZE に入れる。
# $1 本文、$2 署名、$3 対象環境。対象環境の配布物がなければ BV_M_NAME は空。
bv_load_manifest() {
  local line item
  bv_verify "$1" "$2" || return 1
  bv_read_line "$1" || { echo "配布物一覧の形が正規形ではありません: $1" >&2; return 1; }
  line="$BV_LINE"
  [[ "$line" =~ $BV_MANIFEST_RE ]] || { echo "配布物一覧を解析できませんでした: $1" >&2; return 1; }
  [[ "$line" =~ ^[{]\"version\":\"([0-9.]+)\" ]]
  BV_M_VERSION="${BASH_REMATCH[1]}"
  BV_M_NAME=""
  BV_M_SHA=""
  BV_M_SIZE=""
  while IFS= read -r item; do
    [[ "$item" =~ ^[{]\"target\":\"([^\"]+)\",\"name\":\"([^\"]+)\",\"sha256\":\"([0-9a-f]+)\",\"size\":([0-9]+)[}]$ ]] || continue
    ((BASH_REMATCH[4] <= BV_MAX_BINARY_BYTES)) || { echo "配布物の大きさが範囲外です: ${BASH_REMATCH[4]}" >&2; return 1; }
    if [ "${BASH_REMATCH[1]}" = "$3" ]; then
      [ -z "$BV_M_NAME" ] || { echo "同じ対象環境の配布物が重複しています: $3" >&2; return 1; }
      BV_M_NAME="${BASH_REMATCH[2]}"
      BV_M_SHA="${BASH_REMATCH[3]}"
      BV_M_SIZE="${BASH_REMATCH[4]}"
    fi
  done < <(printf '%s\n' "$line" | grep -oE "$BV_ASSET")
}

# ファイルの中身（この環境向けの SHA-256 と大きさ）が一致する検証済みの版を出力する。ファイルは実行しない。
# 探す先は状態フォルダの releases/*.manifest と、配布フォルダの board-manifest.json。
# $1 調べるファイル、$2 状態フォルダ、$3 配布フォルダ、$4 対象環境。
bv_identify() {
  local file="$1" state="$2" dir="$3" platform="$4" sha size saved
  [ -f "$file" ] && [ ! -L "$file" ] || return 1
  size="$(bv_size "$file")"
  ((size > 0 && size <= BV_MAX_BINARY_BYTES)) || return 1
  sha="$(bv_sha256 "$file")"
  for saved in "$state"/releases/*.manifest; do
    bv_split_saved "$saved" "$BV_TMP/m" || continue
    if bv_load_manifest "$BV_TMP/m.body" "$BV_TMP/m.sig" "$platform" 2> /dev/null \
      && [ "$BV_M_SHA" = "$sha" ] && [ "$BV_M_SIZE" = "$size" ]; then
      echo "$BV_M_VERSION"
      return 0
    fi
  done
  if [ -f "$dir/board-manifest.json" ] && [ -f "$dir/board-manifest.json.sig" ] \
    && bv_load_manifest "$dir/board-manifest.json" "$dir/board-manifest.json.sig" "$platform" 2> /dev/null \
    && [ "$BV_M_SHA" = "$sha" ] && [ "$BV_M_SIZE" = "$size" ]; then
    echo "$BV_M_VERSION"
    return 0
  fi
  return 1
}

# 検証済みの配布物一覧を状態フォルダへ保存する（本体の save_manifest と同じ形式）。$1 本文、$2 署名、$3 状態フォルダ、$4 版。
bv_save_manifest() {
  local dest="$3/releases/$4.manifest" tmp
  mkdir -p "$3/releases" || return 1
  tmp="$3/releases/.board-tmp-manifest-$$"
  if { tr -d '\r\n' < "$2"; echo; cat "$1"; } > "$tmp" && mv -f "$tmp" "$dest"; then
    return 0
  fi
  rm -f "$tmp"
  return 1
}

# --- 排他 -------------------------------------------------------------------

# 状態フォルダの lock を、本体（flock(2)）と同じ方式で排他する。開いた記述子 9 が閉じると外れる。
bv_lock() {
  mkdir -p "$1" || bv_die "$1 を作れませんでした"
  exec 9>> "$1/lock" || bv_die "$1/lock を開けませんでした"
  if [ -x /usr/bin/flock ]; then
    /usr/bin/flock -n 9 && return 0
  elif [ -x /usr/bin/perl ]; then
    /usr/bin/perl -MFcntl=:flock -e 'open(my $f, ">&=", 9) or exit 2; flock($f, LOCK_EX | LOCK_NB) or exit 1' && return 0
  else
    bv_die "排他の手段（/usr/bin/flock か /usr/bin/perl）がないため実行しません"
  fi
  bv_die "他の更新・自動適用・ロールバックが実行中です。終わってからもう一度実行してください"
}

# --- 表示（本体の status_lines / guidance と同じ文面） --------------------------

bv_describe_standing() {
  case "$BV_STANDING" in
    revoked) echo "撤回済み（$BV_DETAIL）の" ;;
    below) echo "最低対応版 $BV_DETAIL より古い" ;;
    *) echo "使える版の" ;;
  esac
}

bv_status_lines() { # 現在の版
  local latest
  echo "現在の版: $1"
  latest="$(bv_latest)"
  if [ -n "$latest" ]; then echo "最新版: $latest"; else echo "最新版: なし（使える版が公開されていません）"; fi
  bv_standing "$1"
  case "$BV_STANDING" in
    revoked) echo "状態: 撤回済み（$BV_DETAIL）。生成は止まります" ;;
    below) echo "状態: 最低対応版 $BV_DETAIL 未満。生成は止まります" ;;
    *) echo "状態: 使用できます" ;;
  esac
}

# $1 現在の版、$2 update（board update を持つ版）か legacy（持たない旧版）。
bv_guidance() {
  local current="$1" mode="$2" latest
  latest="$(bv_latest)"
  if [ -z "$latest" ]; then
    echo "提案: なし（使える版がまだ公開されていません）。修正版の公開を待ってから board update check を実行してください。"
    return
  fi
  if bv_version_gt "$latest" "$current"; then
    if [ "$mode" = legacy ]; then
      echo "提案: $latest へ更新できます。この版には board update がないため、利用者の承認を得てから配布リポジトリを更新（git pull）し、./install.sh を実行します（install.sh が実行前に署名とSHA-256を確かめます）。"
    else
      echo "提案: $latest へ更新できます。利用者の承認を得てから board update apply --version $latest を実行します（直前の版は board.prev として残ります）。"
    fi
    return
  fi
  if bv_usable "$current"; then
    echo "提案: なし（最新です）"
    return
  fi
  echo "提案: $current より新しい使える版は公開されていません（更新候補なし）。"
  echo "使える下位版 $latest へ戻せます:"
  echo "  - 直前の版（board.prev）が使える版なら board update rollback（または ./rollback.sh）"
  if [ "$mode" = legacy ]; then
    echo "  - それ以外は、利用者の承認を得てから配布リポジトリの $latest を取得し ./install.sh を実行"
  else
    echo "  - それ以外は、利用者の承認を得てから board update apply --version $latest"
  fi
}
