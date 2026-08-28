#!/usr/bin/env bash
# AppHarbor カートリッジ開発環境のセットアップ
#
# 手元の PC でも Codespaces でも、同じこれ 1 本で用意できる:
#   - 手元の PC : このカートリッジのフォルダで `bash .devcontainer/setup.sh`
#   - Codespaces: devcontainer.json の postCreate から自動実行される
#
# やること:
#   1. AppHarbor Studio を取ってくる（毎回 clone するので常に最新が届く）
#   2. Studio の registry を空にする（他人の private カートリッジを引きに行かせない）
#   3. このカートリッジを Studio の cartridges/_local/<id> に symlink で繋ぐ
#   4. Studio の依存をインストール
#
# 設計: AppHarbor リポジトリ docs/plan-cartridge-distribution.md
set -euo pipefail

STUDIO_REPO="https://github.com/Tori-Take/AppHarborStudio.git"
CART_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STUDIO_DIR="$(dirname "$CART_DIR")/.studio"

# カートリッジ id は manifest.json から読む（フォルダ名とは限らないため）。
# パスは引数で渡す（文字列に埋め込むと、スペースや非 ASCII を含むパスで壊れる）。
CART_ID="$(node -e "const fs=require('fs');process.stdout.write(JSON.parse(fs.readFileSync(process.argv[1],'utf8')).id||'')" "$CART_DIR/manifest.json")"
if [ -z "$CART_ID" ]; then
  echo "❌ manifest.json から id を読めませんでした。" >&2
  exit 1
fi
echo "▶ カートリッジ: $CART_ID"

# ── 1. Studio を取得（既にあれば更新）──────────────────────────
if [ -d "$STUDIO_DIR/.git" ]; then
  echo "▶ Studio を更新中..."
  git -C "$STUDIO_DIR" fetch --depth 1 origin main
  git -C "$STUDIO_DIR" reset --hard origin/main
else
  echo "▶ AppHarbor Studio を取得中..."
  git clone --depth 1 "$STUDIO_REPO" "$STUDIO_DIR"
fi

# ── 2. registry を空にする ────────────────────────────────────
# 既定の registry には Tori-Take の private カートリッジが並んでいる。
# そのままだと起動のたびに clone 失敗のエラーが出続けるため、空にする。
# 自分のカートリッジは _local への symlink で認識される（registry 登録は不要）。
printf 'version: 1\ncartridges: []\n' > "$STUDIO_DIR/cartridges-registry.yaml"
echo "▶ registry を空にしました（自分のカートリッジは _local 経由で読み込まれます）"

# ── 3. このカートリッジを Studio に繋ぐ ───────────────────────
mkdir -p "$STUDIO_DIR/cartridges/_local"
LINK="$STUDIO_DIR/cartridges/_local/$CART_ID"
rm -rf "$LINK"
ln -s "$CART_DIR" "$LINK"
echo "▶ 接続: cartridges/_local/$CART_ID → $CART_DIR"

# ── 4. Studio の依存をインストール ────────────────────────────
echo "▶ Studio の依存をインストール中（数分かかります）..."
npm --prefix "$STUDIO_DIR" ci --no-audit --no-fund

cat <<EOS

✅ 準備ができました。

  Studio を起動:   npm --prefix ../.studio run dev
  カートリッジ:     http://localhost:3200/org/studio-sandbox/apps/$CART_ID

AI に開発を任せる場合は、Studio を起動した状態で Claude Code に話しかけてください
（.mcp.json 同梱済み。AI が Studio を直接操作してテスト・修正できます）。
EOS
