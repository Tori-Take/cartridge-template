-- ============================================================
-- カートリッジのテーブル定義（単一ソース）
--
-- このファイルは:
--   - Studio ローカル: PGlite に起動時に自動適用
--   - Studio デプロイ版: studio スキーマへ migration として適用
--   - AppHarbor 本番: public スキーマへ migration として適用
--
-- 必須ルール:
--   1. 全テーブルに organization_id を持たせる（マルチテナント境界）
--   2. 表の鍵（RLS と GRANT）は「まず全部閉じて、要るものだけ開ける」
--      読むのは同じ会社・書くのは自分の行だけ。下の「表の鍵」欄を参照
--   3. CREATE ... IF NOT EXISTS / ADD COLUMN IF NOT EXISTS で冪等に書く
--   4. update_updated_at() トリガで updated_at を自動更新
-- ============================================================

-- サンプルテーブル: my_items（自由に書き換えてください）
CREATE TABLE IF NOT EXISTS my_items (
  id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID        NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  name            TEXT        NOT NULL,
  description     TEXT,
  status          TEXT        NOT NULL DEFAULT 'active'
                              CHECK (status IN ('active', 'archived')),
  created_by      UUID        REFERENCES profiles(id),
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 検索用インデックス
CREATE INDEX IF NOT EXISTS idx_my_items_org_created
  ON my_items(organization_id, created_at DESC);

-- 更新時刻自動更新トリガ
DROP TRIGGER IF EXISTS set_updated_at ON my_items;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON my_items
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ============================================================
-- 表の鍵（RLS と GRANT）
--
-- AppHarbor の標準（2026-12-13〜）:「まず全部閉じて、要るものだけ開ける」
--   - 読む       : 同じ会社の行だけ
--   - 足す・直す・消す : 自分が作った行だけ（created_by = 自分）
--   - 未ログイン（anon）: 何もできない
--
--   なぜ: 以前の見本は「同じ会社なら 読む・足す・直す・消す が全部できる（FOR ALL）」だった。
--         それだと同じ会社の人が、ブラウザの開発者ツールから他人の行を書き換えたり
--         消したりできてしまう（画面の権限チェックをすり抜ける）。
--
--   この見本は manifest の dataAccess: "scoped"（利用者の鍵 = createServerSupabase で
--   読み書きする作り）向け。管理者が他人の行を直す・消すような処理が要るなら、
--   その処理だけは dataAccess: "privileged" にしてサーバー（getAdminSupabase）で
--   requireApp() の役割を確かめてから行い、下の (P) の形にする。
--
-- Studio ローカル（PGlite）は service_role 相当で動くので、ここは本番（AppHarbor）で効く。
-- ============================================================
ALTER TABLE my_items ENABLE ROW LEVEL SECURITY;

-- 1) 許可（GRANT）: いったん全部外してから、要るものだけ付け直す
--    （Supabase は新しい表に anon・authenticated の全権限を自動で付けることがあるため）
REVOKE ALL ON my_items FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON my_items TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON my_items TO service_role;

-- 2) 決まり（RLS）: 古い見本の決まりが残っていたら外す（流し直しても同じ結果になるように）
DROP POLICY IF EXISTS "org_isolation" ON my_items;

-- 読む: 同じ会社の行だけ
DROP POLICY IF EXISTS my_items_select ON my_items;
CREATE POLICY my_items_select ON my_items
  FOR SELECT TO authenticated
  USING (organization_id IN (SELECT organization_id FROM profiles WHERE id = auth.uid()));

-- 足す: 自分の会社に、自分名義でだけ
DROP POLICY IF EXISTS my_items_insert ON my_items;
CREATE POLICY my_items_insert ON my_items
  FOR INSERT TO authenticated
  WITH CHECK (
    organization_id IN (SELECT organization_id FROM profiles WHERE id = auth.uid())
    AND created_by = auth.uid()
  );

-- 直す: 自分の行だけ（会社や作成者を書き換えて他へ移すことも止める）
DROP POLICY IF EXISTS my_items_update ON my_items;
CREATE POLICY my_items_update ON my_items
  FOR UPDATE TO authenticated
  USING (
    organization_id IN (SELECT organization_id FROM profiles WHERE id = auth.uid())
    AND created_by = auth.uid()
  )
  WITH CHECK (
    organization_id IN (SELECT organization_id FROM profiles WHERE id = auth.uid())
    AND created_by = auth.uid()
  );

-- 消す: 自分の行だけ（消させないなら、この決まりと GRANT の DELETE を外す）
DROP POLICY IF EXISTS my_items_delete ON my_items;
CREATE POLICY my_items_delete ON my_items
  FOR DELETE TO authenticated
  USING (
    organization_id IN (SELECT organization_id FROM profiles WHERE id = auth.uid())
    AND created_by = auth.uid()
  );

-- (P) dataAccess: "privileged"（読み書きを全部サーバー = getAdminSupabase で行う作り）なら、
--     上の 1)〜2) の代わりに次の形にする。ブラウザからは誰も直接触れなくなる（いちばん固い）。
--
-- REVOKE ALL ON my_items FROM anon, authenticated;
-- GRANT SELECT, INSERT, UPDATE, DELETE ON my_items TO service_role;
-- DROP POLICY IF EXISTS my_items_server_only ON my_items;
-- CREATE POLICY my_items_server_only ON my_items
--   FOR ALL TO anon, authenticated
--   USING (false) WITH CHECK (false);
