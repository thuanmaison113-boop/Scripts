DROP VIEW IF EXISTS data_tool_putaway_pending;
CREATE VIEW data_tool_putaway_pending AS
SELECT
    put_away_bin                              AS batch,
    shop_code,
    shop_name,
    box_qty,
    NULLIF(input_standard, 0)                 AS product_qty,
    NULLIF(input_taras_defect, 0)             AS taras_qty,
    NULLIF(input_paper_bag, 0)                AS paper_qty,
    NULLIF(input_visual_merchandising, 0)     AS vm_qty,
    delivery_order_num                        AS do_num
FROM inbound
WHERE current_action = 'post'
  AND status <> 'complete'
ORDER BY put_away_bin, arrival_date, shop_name;


-- =====================================================================================================================
-- PROPOSAL (Claude, 2026-12-20, your ASK "brand_section is not flexible") - NOT applied. Main DB pbi_supplier.
-- Goal: a new kind of product = a new ROW, never a new column. Old readers keep working unchanged.
-- STEP 1 only (safe, adds; changes nothing that exists). Step 2 is below, commented out, for later.
-- Run on a copy first; check with the SELECTs at the end. Undo step 1: DROP the 2 views, 2 triggers, 2 tables made here.
-- =====================================================================================================================
BEGIN;

-- 1. The kinds of product (one row each). sort = column order in tools.
CREATE TABLE IF NOT EXISTS section_type (
    type_code   TEXT PRIMARY KEY,                         -- multi, shoe, bag ... (small letters, no space)
    type_name   TEXT NOT NULL UNIQUE,                     -- Multi (801/802/803), Shoe ...
    wide_column TEXT UNIQUE,                              -- the old brand_section column it mirrors ('-' = new type, no column)
    sort        INTEGER NOT NULL DEFAULT 100,
    note        TEXT DEFAULT '-'
);
INSERT OR IGNORE INTO section_type (type_code, type_name, wide_column, sort) VALUES
 ('multi','Multi (801/802/803)','multi_type',10), ('shoe','Shoe','shoe',20), ('bag','Bag','bag',30), ('wallet','Wallet','wallet',40),
 ('vmr','VMR','vmr',50), ('sandal','Sandal','sandal',60), ('uniform','Uniform','uniform',70), ('gwp','GWP','gwp',80),
 ('paper_bag','Paper bag','paper_bag',90), ('clothes','Clothes','clothes',100), ('strap','Strap','strap',110);

-- 2. Brand x type -> section code (long shape). No row = the brand has no section for that type.
CREATE TABLE IF NOT EXISTS brand_section_code (
    brand_code   TEXT NOT NULL REFERENCES brand(brand_code) ON UPDATE CASCADE,
    type_code    TEXT NOT NULL REFERENCES section_type(type_code) ON UPDATE CASCADE,
    section_code TEXT NOT NULL CHECK (section_code GLOB '[A-Z0-9][A-Z0-9]*' AND length(section_code) BETWEEN 2 AND 4),
    PRIMARY KEY (brand_code, type_code)
);
CREATE INDEX IF NOT EXISTS idx_brand_section_code_code ON brand_section_code(section_code);

-- 3. One section code = one brand (the WMS risk you named): refused at the database, whoever writes.
CREATE TRIGGER IF NOT EXISTS brand_section_code_one_brand_insert
BEFORE INSERT ON brand_section_code
WHEN EXISTS (SELECT 1 FROM brand_section_code x WHERE x.section_code = NEW.section_code AND x.brand_code <> NEW.brand_code)
BEGIN SELECT RAISE(ABORT, 'section_code already belongs to another brand'); END;
CREATE TRIGGER IF NOT EXISTS brand_section_code_one_brand_update
BEFORE UPDATE OF section_code, brand_code ON brand_section_code
WHEN EXISTS (SELECT 1 FROM brand_section_code x WHERE x.section_code = NEW.section_code AND x.brand_code <> NEW.brand_code)
BEGIN SELECT RAISE(ABORT, 'section_code already belongs to another brand'); END;

-- 4. Fill from today's brand_section ('-' and empty left out).
INSERT OR IGNORE INTO brand_section_code (brand_code, type_code, section_code)
SELECT brand_code, goods_type, section_code FROM data_tool_brand_section_code;

-- 5. Data check: rows where the old wide table and the new long table differ (must be 0 rows while both live).
CREATE VIEW IF NOT EXISTS vw_check_brand_section_sync AS
SELECT 'only in brand_section' AS issue, o.brand_code, o.goods_type AS type_code, o.section_code
FROM data_tool_brand_section_code o
LEFT JOIN brand_section_code n ON n.brand_code = o.brand_code AND n.type_code = o.goods_type AND n.section_code = o.section_code
WHERE n.brand_code IS NULL
UNION ALL
SELECT 'only in brand_section_code', n.brand_code, n.type_code, n.section_code
FROM brand_section_code n JOIN section_type t ON t.type_code = n.type_code AND t.wide_column IS NOT NULL AND t.wide_column <> '-'
LEFT JOIN data_tool_brand_section_code o ON o.brand_code = n.brand_code AND o.goods_type = n.type_code AND o.section_code = n.section_code
WHERE o.brand_code IS NULL;

COMMIT;

-- Checks after step 1 (expected: same row count as data_tool_brand_section_code; 0 rows in the sync check):
-- SELECT (SELECT COUNT(*) FROM data_tool_brand_section_code), (SELECT COUNT(*) FROM brand_section_code);
-- SELECT * FROM vw_check_brand_section_sync;

-- =====================================================================================================================
-- STEP 2 (LATER, only after your OK and after step 1 has run a while with 0 rows in the sync check):
-- brand_section_code becomes the master; the old wide table becomes a VIEW with the same name and columns, so
-- pullback_bins, check_bin, multi_gr, data_tool_shop_code_map and the 2 support_bin_putaway triggers read it unchanged.
-- New types (wide_column '-') appear only in the long table and in data_tool_brand_section_code.
-- =====================================================================================================================
 BEGIN;
 ALTER TABLE brand_section RENAME TO brand_section_old_2026;          -- kept, not dropped (undo = rename back)
 DROP TRIGGER IF EXISTS brand_section_insert_brand_name;               -- brand_name now comes from brand in the view
 CREATE TABLE brand_info (brand_code TEXT PRIMARY KEY REFERENCES brand(brand_code) ON UPDATE CASCADE,
                          prefix TEXT DEFAULT '-', note TEXT DEFAULT '-');
 INSERT INTO brand_info SELECT brand_code, prefix, note FROM brand_section_old_2026;
 CREATE VIEW brand_section AS
 SELECT i.rowid AS id, i.brand_code, COALESCE(b.brand_name, '-') AS brand_name, i.prefix,
   COALESCE(MAX(CASE c.type_code WHEN 'multi'     THEN c.section_code END), '-') AS multi_type,
   COALESCE(MAX(CASE c.type_code WHEN 'shoe'      THEN c.section_code END), '-') AS shoe,
   COALESCE(MAX(CASE c.type_code WHEN 'bag'       THEN c.section_code END), '-') AS bag,
   COALESCE(MAX(CASE c.type_code WHEN 'wallet'    THEN c.section_code END), '-') AS wallet,
   COALESCE(MAX(CASE c.type_code WHEN 'vmr'       THEN c.section_code END), '-') AS vmr,
   COALESCE(MAX(CASE c.type_code WHEN 'sandal'    THEN c.section_code END), '-') AS sandal,
   COALESCE(MAX(CASE c.type_code WHEN 'uniform'   THEN c.section_code END), '-') AS uniform,
   COALESCE(MAX(CASE c.type_code WHEN 'gwp'       THEN c.section_code END), '-') AS gwp,
   COALESCE(MAX(CASE c.type_code WHEN 'paper_bag' THEN c.section_code END), '-') AS paper_bag,
   COALESCE(MAX(CASE c.type_code WHEN 'clothes'   THEN c.section_code END), '-') AS clothes,
   COALESCE(MAX(CASE c.type_code WHEN 'strap'     THEN c.section_code END), '-') AS strap,
   i.note
 FROM brand_info i LEFT JOIN brand b ON b.brand_code = i.brand_code
 LEFT JOIN brand_section_code c ON c.brand_code = i.brand_code
 GROUP BY i.brand_code;
 DROP VIEW data_tool_brand_section_code;
 CREATE VIEW data_tool_brand_section_code AS
 SELECT c.section_code, c.brand_code, COALESCE(b.brand_name, '-') AS brand_name, c.type_code AS goods_type
 FROM brand_section_code c LEFT JOIN brand b ON b.brand_code = c.brand_code;
 DROP VIEW vw_check_brand_section_sync;
 COMMIT;




