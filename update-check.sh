#!/bin/bash
# board CLI 自動更新チェック
# GitHub Releases の最新版を確認し、新しければ取得して差し替える
set -e
REPO="${BOARD_REPO:-t19930430/board-cli}"
DIR="$(cd "$(dirname "$0")" && pwd)"
CURRENT="$("$DIR/board" --version 2>/dev/null || echo unknown)"
LATEST="$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" | grep '"tag_name"' | head -1 | cut -d'"' -f4)"
echo "current=$CURRENT latest=$LATEST"
if [ -n "$LATEST" ] && [ "$LATEST" != "$CURRENT" ]; then
  echo "update available: $LATEST"
  # 取得と差し替えは Muse 側の定期実行で行う
fi
