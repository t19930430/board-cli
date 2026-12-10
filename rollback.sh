#!/bin/bash
# board を直前の版（board.prev）へ戻す。`board update rollback` と同じ規則で、board 本体には頼らずに行う。
# - どちらの実行ファイルも起動しない（壊れた版・止まらない版でも戻せる）。版は署名つきの配布物一覧との
#   SHA-256・大きさの照合で決める。
# - 戻し先が署名つきの配布物一覧のどれとも一致しない、または撤回済み・最低対応版未満なら戻さない。
#   撤回状態は最新の更新情報、取れなければ最後に検証した更新情報（または同梱）で確かめる。
# - 本体と同じ .board-update/lock で排他する。入れ替えの途中で失敗したら元の状態へ戻す。
# - 戻した後は、戻す前の版以下の修正版を自動適用しない（.board-update/auto-hold.json）。
# - 戻す前の版は board.prev に入れ替わるので、もう一度実行すると元に戻る（その版も同じ検証を通る場合）。
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/board-verify.sh
. "$DIR/lib/board-verify.sh"
bv_init

[ "$#" -eq 0 ] || { echo "使い方: $0" >&2; exit 2; }
BOARD="$DIR/board"
PREV="$DIR/board.prev"
STATE="$DIR/.board-update"
PLATFORM="$(bv_platform)"

bv_lock "$STATE"

if [ ! -e "$PREV" ] && [ ! -L "$PREV" ]; then
  bv_die "直前の版（$PREV）がありません。戻せる版は更新を一度適用した後に作られます"
fi
[ -f "$PREV" ] && [ ! -L "$PREV" ] || bv_die "$PREV が通常のファイルではないため戻しません"

TO="$(bv_identify "$PREV" "$STATE" "$DIR" "$PLATFORM")" \
  || bv_die "直前の版（$PREV）が署名つきの配布物一覧のどれとも一致しないため戻しません（改変・破損の可能性があります）"

bv_effective_policy "$STATE" "$DIR" \
  || bv_die "更新情報を検証できないため、戻し先 $TO の撤回状態を確かめられません（$BV_NOTE）"
[ -z "$BV_NOTE" ] || echo "警告: $BV_NOTE" >&2

FROM=""
HAD_BOARD=0
if [ -e "$BOARD" ] || [ -L "$BOARD" ]; then
  HAD_BOARD=1
  FROM="$(bv_identify "$BOARD" "$STATE" "$DIR" "$PLATFORM" || true)"
fi

bv_standing "$TO"
if [ "$BV_STANDING" != supported ]; then
  {
    echo "直前の版 $TO は$(bv_describe_standing)ため戻しません。"
    bv_guidance "${FROM:-$TO}" update
  } >&2
  exit 1
fi

if [ "$HAD_BOARD" -eq 1 ]; then
  ASIDE="$DIR/.board-tmp-rollback-$$"
  rm -f "$ASIDE"
  ln "$BOARD" "$ASIDE" 2> /dev/null || cp -p "$BOARD" "$ASIDE" \
    || bv_die "戻せませんでした（元のままです）: $BOARD を退避できませんでした"
  if ! mv -f "$PREV" "$BOARD"; then
    rm -f "$ASIDE"
    bv_die "戻せませんでした（元のままです）"
  fi
  if ! mv -f "$ASIDE" "$PREV"; then
    if mv -f "$BOARD" "$PREV" && mv -f "$ASIDE" "$BOARD"; then
      bv_die "戻す前の版を $PREV に残せなかったため、元の状態に戻しました"
    fi
    bv_die "戻す前の版を残せず、元の状態にも戻せませんでした。戻す前の版は $ASIDE、直前の版は $BOARD にあります"
  fi
else
  mv -f "$PREV" "$BOARD" || bv_die "戻せませんでした（元のままです）"
fi

# 自動適用の保留（本体の auto-hold.json と同じ形）
if [ -n "$FROM" ]; then THROUGH="\"$FROM\""; else THROUGH=null; fi
HOLD_TMP="$STATE/.board-tmp-hold-$$"
if printf '{\n  "skip_through": %s,\n  "set_at": "%s",\n  "set_by": "rollback.sh"\n}\n' "$THROUGH" "$(bv_utc_now)" > "$HOLD_TMP" \
  && mv -f "$HOLD_TMP" "$STATE/auto-hold.json"; then
  :
else
  rm -f "$HOLD_TMP"
  echo "警告: 自動適用の保留を記録できませんでした" >&2
fi

if [ "$HAD_BOARD" -eq 1 ]; then
  echo "直前の版へ戻しました: ${FROM:-不明} → $TO"
  echo "戻す前の版は $PREV に残っています"
else
  echo "本体がなかったため、直前の版 $TO から復旧しました（$PREV はなくなりました）"
fi
if [ -n "$FROM" ]; then
  echo "自動適用の保留: $FROM 以下の修正版は自動適用しません。$FROM より新しい修正版が公開されると自動適用を再開します"
else
  echo "自動適用の保留: 戻す前の版を確認できなかったため、自動適用を止めています。board update apply --version X.Y.Z か board update consent yes で再開します"
fi
