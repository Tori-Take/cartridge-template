# AppHarbor Cartridge Template 📦

AppHarbor カートリッジを最速で開発開始するためのテンプレートリポジトリ。

## クイックスタート

### 1. このリポをテンプレートとして使う

GitHub の **「Use this template」→「Create a new repository」** をクリック、
または:

```bash
gh repo create my-cartridge --template Tori-Take/cartridge-template --public
```

### 2. 手元の PC で動かす

クローンしたフォルダで、次を 1 回だけ実行します。

```bash
bash .devcontainer/setup.sh
```

これだけで **AppHarbor Studio（カートリッジの試験場）が自動で用意されます**。
中でやっているのは次の 4 つです（中身は `.devcontainer/setup.sh` を読めば分かります）:

1. Studio を隣のフォルダ（`../.studio`）に取得する
2. Studio の設定を空にする（他人のカートリッジを読みに行かせない）
3. このカートリッジを Studio に繋ぐ
4. Studio の依存をインストールする

準備ができたら Studio を起動:

```bash
npm --prefix ../.studio run dev
```

→ `http://localhost:3200/org/studio-sandbox/apps/my-cartridge` で動作確認できます。

**ファイルを編集すればそのまま画面に反映されます。**
Studio は毎回 GitHub から取得されるので、`setup.sh` を再実行すれば常に最新版になります。

> 必要なもの: Node.js 22 以上と git だけです。

### 2.1. AI に開発を任せる（ここが本命）

Studio を起動した状態で **Claude Code に「こういうアプリを作りたい」と話しかけるだけ**です。
`.mcp.json` が同梱されているので、AI が Studio を直接操作できます:

- 規約と SDK の使い方を自分で読む
- テスト用データを入れて画面を開き、**エラーが出たら自分で直す**
- 「他組織のデータが見えないこと」を SQL で直接検証する

つまり、**動作確認と修正のループを AI が自分で回せます。**
人がやるのは「何を作りたいか話すこと」と「最後に画面を見て確かめること」です。

### 2.2. （任意）Codespaces を使う

PC に何も入れたくない場合は、GitHub 上だけで開発できます。
作ったリポジトリで **「Code」→「Codespaces」→「Create codespace on main」**。
開くと上記のセットアップが自動で走ります（初回は数分かかります）。

> ⚠ Codespaces は無料枠を超えると課金されます。使わないときは停止・削除してください。

### 2.5. push すると自動で規約チェックが走る

このテンプレートには `.github/workflows/cartridge-check.yml` が同梱されており、
push のたびに **AppHarbor 本体と同じ検査エンジン**（`@appharbor/sdk/kit`）で
自分のカートリッジを検査します。設定は不要です。

検査される内容（本体に取り込む時と同じ基準）:

- `manifest.json` の必須項目・テーブル名の命名規則
- `db/schema.sql` の RLS 有効化・ポリシーの有無
- 禁止 import（`@/lib/` など本体の内部モジュール）
- `dataAccess: "scoped"` なのに `getAdminSupabase()`（マスターキー）を使っていないか

**ここが赤いまま提出しても本番には入りません。**先に自分で緑にしてください。

### 3. AI でブラッシュアップ

このリポジトリには AI アシスタント向け規約ファイルが含まれています:

- `CLAUDE.md` — Claude Code 用（最も詳細）
- `.cursorrules` — Cursor 用
- `.github/copilot-instructions.md` — GitHub Copilot 用
- `AGENTS.md` — その他の AI エージェント用

→ AI ツールがこれを自動読込するので、AppHarbor 規約に沿った
コード生成がそのまま行えます。

### 4. 本番（AppHarbor）に載せる

本番反映は **「固定タグを打つ → AppHarbor 本体の registry がそのタグを指す PR をマージする」
時だけ**行われます。main に push しただけでは本番に反映されません（意図的にそうしています。
未レビューの変更が全社の本番ビルドに流れ込むのを防ぐため）。

手順:

1. `manifest.json` の `version` を上げて main に push
2. その時点にタグを打つ（例: `git tag v0.2.0 && git push origin v0.2.0`）
3. AppHarbor 本体の `cartridges-registry.yaml` で自分の `ref:` を新しいタグに変える PR を出す
4. その PR で**本体側の審査 CI が自動で走る**（`cartridge-registry-check.yml`）
5. 管理者がレビューしてマージ → 次の本番ビルドから反映

> Studio を使っている場合は、Stage 5 の「更新 PR を作成」ボタンが
> 2〜3 を自動でやってくれます。

---

## 含まれる内容

```
.
├── manifest.json                    カートリッジ定義（id / version / 権限）
├── icon.svg                         アイコン
├── db/
│   ├── schema.sql                  サンプルテーブル (my_items)
│   └── sample-data.sql             サンプルデータ
├── routes/
│   ├── page.tsx                    一覧ページ
│   ├── new/page.tsx                新規作成フォーム
│   ├── new/actions.ts              Server Action
│   └── [id]/page.tsx               詳細ページ
├── docs/                            📚 AI が深く参照するドキュメント
│   ├── cookbook.md                 実装パターン集（10 種類）
│   ├── sdk-reference.md            @/sdk 全 API リファレンス
│   ├── pitfalls.md                 AI が間違えがちな罠
│   └── prompts.md                  効果的なプロンプト例
├── CLAUDE.md                        AI 向けエントリーポイント
├── .cursorrules                     Cursor 用規約
├── .github/copilot-instructions.md  Copilot 用規約
└── AGENTS.md                        汎用 AI エージェント用
```

## 重要なルール

| ルール | 理由 |
|---|---|
| 全テーブルに `organization_id` を持たせる | マルチテナント境界を保証 |
| 全クエリは `organization_id` でフィルタ | テナント越境防止 |
| Server Action は `requireApp()` から始める | 認証 + 権限チェック |
| スキーマは冪等に書く | 再適用時のエラー回避 |
| 表の鍵は「まず全部閉じて、要るものだけ開ける」（読むのは同じ会社・書くのは自分の行だけ・GRANT も書く） | 同じ会社の人による書き換え・削除と、他社からの読み取りを防ぐ |

詳細は `CLAUDE.md` を参照してください。

## 参考実装

実用的なカートリッジ例: **[Tori-Take/cart-patrol-navi](https://github.com/Tori-Take/cart-patrol-navi)**
（安全パトロール管理アプリ。ワークフロー、CSV インポート、PDF 出力など）

## ライセンス

MIT
