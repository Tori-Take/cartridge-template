-- typical: ふつうの状態（動作確認用に数件のデータ）
-- Studio MCP の db_seed（scenario="typical"）または Studio UI から投入する。
-- 冪等ではない（毎回 db_reset してから投入する前提）。

INSERT INTO my_items (organization_id, name, description, status, created_by) VALUES
  ('11111111-1111-1111-1111-111111111111', 'サンプル項目A', '初期データの例です。', 'active', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'),
  ('11111111-1111-1111-1111-111111111111', 'サンプル項目B', '2つめの項目。', 'active', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'),
  ('11111111-1111-1111-1111-111111111111', '古い項目C', 'アーカイブ済みの例。', 'archived', 'dddddddd-dddd-dddd-dddd-dddddddddddd');
