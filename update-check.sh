#!/bin/bash
# board CLI 更新確認
#   ./update-check.sh         新版を確認して提案する（既定。差し替えはしない）
#   ./update-check.sh --auto  定期実行用。インストール時に同意した場合だけ、同一メジャー・同一マイナーで
#                             修正番号だけが上がる版（x.y.z の z だけが上がる版）のうち、撤回されておらず
#                             署名とSHA-256の検証を通ったものを適用する。それ以外は提案のみ
# 差し替えは利用者の承認後に ./board update apply --version X.Y.Z で行う。戻すときは ./rollback.sh。
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/board-verify.sh
. "$DIR/lib/board-verify.sh"
bv_init

BOARD="$DIR/board"
STATE="$DIR/.board-update"

case "$#:${1:-}" in
  0:) MODE=check ;;
  1:--auto) MODE=auto ;;
  *) echo "使い方: $0 [--auto]" >&2; exit 2 ;;
esac

# 本体の完全性を確認する（署名つき配布物一覧の SHA-256・大きさと一致するか）。
# 一致しない本体には更新処理を委譲しない（自動適用もしない）。旧版向けの提案表示だけ行う。
IDENTIFIED=0
if bv_identify "$BOARD" "$STATE" "$DIR" "$(bv_platform)" > /dev/null; then
  IDENTIFIED=1
else
  echo "警告: board の完全性を確認できませんでした（改変・破損の可能性）。更新処理は委譲せず、提案のみ行います。install.sh で入れ直してください" >&2
  if [ "$MODE" = auto ]; then
    echo "自動適用: 完全性を確認できないため行いません" >&2
    exit 1
  fi
fi

# board update に対応した版（0.2.0 以降）は、署名検証つきの本体の処理に任せる。
if [ "$IDENTIFIED" = 1 ] && "$BOARD" --help 2> /dev/null | grep -q "board update"; then
  exec "$BOARD" update "$MODE"
fi

# 0.1.0 など board update を持たない版: 本体と同じ署名つきの更新情報で確認と提案を行う（自動適用はしない）。
# 撤回済み・最低対応版未満なら、その旨と更新手順を表示する（旧版の本体は生成を自分では止められない）。
SHOWN="$("$BOARD" --version 2> /dev/null || true)"
CURRENT="${SHOWN#board-cli }"
if [ "$SHOWN" = "$CURRENT" ] || ! bv_version_ok "$CURRENT"; then
  bv_die "警告: 現在の版を読めませんでした: $BOARD（版表示: ${SHOWN:-なし}）"
fi

bv_effective_policy "$STATE" "$DIR" \
  || bv_die "警告: 更新情報を確認できませんでした（$BV_NOTE）。"
[ -z "$BV_NOTE" ] || echo "警告: $BV_NOTE" >&2

bv_status_lines "$CURRENT"
bv_guidance "$CURRENT" legacy
if [ "$MODE" = auto ]; then
  echo "自動適用: この版には board update がないため行いません（提案のみ）"
fi
bv_standing "$CURRENT"
if [ "$BV_STANDING" != supported ]; then
  echo "警告: この版（board-cli $CURRENT）は$(bv_describe_standing)版です。生成に使わず、上の手順で更新してください。" >&2
fi
if [ -n "$BV_NOTE" ]; then
  echo "警告: 上の表示は最新ではない可能性があります" >&2
  exit 1
fi
