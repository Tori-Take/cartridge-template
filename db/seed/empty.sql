-- empty: まっさらな状態（初回起動の見た目を確認する用）
-- typical / edge を投入した後でも、これを流せば空に戻せる（db_reset より速い）。

TRUNCATE TABLE my_items;
