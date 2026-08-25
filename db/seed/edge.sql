-- edge: 極端な状態。別組織のデータを必ず含める
-- 「他組織のデータが見えないこと」を検証するためのシード。
--
-- Studio の仮組織（studio-sandbox = 11111111-...）は1つしか無いため、
-- ここで検証専用の別組織とユーザーを自前で用意する。
-- この別組織ユーザーは Studio 画面のロール切替（RoleSwitcher）には出てこない。
-- 検証は render ではなく db_query（asUserId 指定）で行う: tests/scenarios.md 参照。

INSERT INTO organizations (id, slug, name) VALUES
  ('99999999-9999-9999-9999-000000000001', 'edge-scenario-org', '別組織（edge検証用）')
  ON CONFLICT (id) DO NOTHING;

INSERT INTO profiles (id, organization_id, org_role, department_id, display_name) VALUES
  ('99999999-9999-9999-9999-0000000000ff', '99999999-9999-9999-9999-000000000001', 'org-admin', null, '別組織ユーザー（edge検証用）')
  ON CONFLICT (id) DO NOTHING;

INSERT INTO my_items (organization_id, name, description, status, created_by) VALUES
  ('11111111-1111-1111-1111-111111111111', '自組織アイテム（見えてよい）', '', 'active', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'),
  ('99999999-9999-9999-9999-000000000001', '別組織アイテム（見えてはいけない）', '', 'active', '99999999-9999-9999-9999-0000000000ff');
