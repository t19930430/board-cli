#!/bin/bash
# board CLI のインストール後処理。
# 1. board を実行する前に、同梱の署名つき配布物一覧（board-manifest.json と .sig）で
#    署名・この環境向けの SHA-256・大きさを確かめる。一致しなければ board を一度も起動せずに止める。
# 2. 版表示が配布物一覧の版と同じかを確かめ、配布物一覧を .board-update/releases/ に保存する
#    （後で board update rollback / rollback.sh がこの版を戻し先として検証できるようにする）。
# 3. 自動適用への同意を一度だけ確認して記録する（記録先: .board-update/consent.json）。
#    現行の範囲で回答済みなら聞き直さない。対話できない環境では記録せず、新版は提案のみ行う。
#   ./install.sh                 対話で確認する
#   ./install.sh --consent yes   利用者に確認済みの回答を記録する（Muse などが代理で入れる場合）
#   ./install.sh --consent no
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/board-verify.sh
. "$DIR/lib/board-verify.sh"
bv_init

BOARD="$DIR/board"
STATE="$DIR/.board-update"
MANIFEST="$DIR/board-manifest.json"
PLATFORM="$(bv_platform)"

CONSENT=""
case "${1:-}" in
  "") [ "$#" -eq 0 ] || { echo "使い方: $0 [--consent yes|no]" >&2; exit 2; } ;;
  --consent)
    case "${2:-}" in
      yes|no) CONSENT="$2" ;;
      *) echo "--consent には yes か no を指定してください" >&2; exit 2 ;;
    esac
    [ "$#" -eq 2 ] || { echo "使い方: $0 [--consent yes|no]" >&2; exit 2; }
    ;;
  *) echo "使い方: $0 [--consent yes|no]" >&2; exit 2 ;;
esac

# --- 実行前の検証（board はまだ起動しない） ---
[ -f "$BOARD" ] && [ ! -L "$BOARD" ] || bv_die "$BOARD がない、または通常のファイルではありません"
[ -f "$MANIFEST" ] && [ -f "$MANIFEST.sig" ] \
  || bv_die "署名つきの配布物一覧（$MANIFEST と .sig）がないため、board を検証できません。実行せずに止めます"
bv_load_manifest "$MANIFEST" "$MANIFEST.sig" "$PLATFORM" \
  || bv_die "配布物一覧を検証できないため、board を実行せずに止めます"
[ -n "$BV_M_NAME" ] \
  || bv_die "同梱の board（$BV_M_VERSION）にはこの環境（$PLATFORM）向けの配布物がありません。実行せずに止めます"
VERSION="$BV_M_VERSION"
SIZE="$(bv_size "$BOARD")"
[ "$SIZE" = "$BV_M_SIZE" ] \
  || bv_die "board の大きさが配布物一覧と一致しません（期待 $BV_M_SIZE、実際 $SIZE）。改変・破損の可能性があるため実行せずに止めます"
SHA="$(bv_sha256 "$BOARD")"
[ "$SHA" = "$BV_M_SHA" ] \
  || bv_die "board のSHA-256が配布物一覧と一致しません（期待 $BV_M_SHA、実際 $SHA）。改変・破損の可能性があるため実行せずに止めます"
echo "検証しました: board $VERSION（$PLATFORM、署名・SHA-256・大きさが一致）"

# --- 検証を通った後で起動する ---
chmod +x "$BOARD" "$DIR/update-check.sh" "$DIR/rollback.sh"
SHOWN="$("$BOARD" --version)"
[ "$SHOWN" = "board-cli $VERSION" ] || bv_die "board の版表示（$SHOWN）が配布物一覧の版 $VERSION と一致しません"
echo "$SHOWN"
bv_save_manifest "$MANIFEST" "$MANIFEST.sig" "$STATE" "$VERSION" \
  || echo "警告: 配布物一覧を $STATE/releases に保存できませんでした（この版へのロールバックは board の更新時に記録されます）" >&2

if [ -z "$CONSENT" ]; then
  "$BOARD" update consent
else
  "$BOARD" update consent --if-unanswered "$CONSENT"
fi
