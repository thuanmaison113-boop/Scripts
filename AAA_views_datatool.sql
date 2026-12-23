CREATE VIEW data_tool_outbound_deli_today AS
SELECT
    o.shop_code,
    o.shop_name,
    o.delivery_order_num AS do_num,
    o.note,
    o.box_qty,
    s.groupx,
    CASE WHEN s.carrier IS NULL OR TRIM(s.carrier) IN ('', '-') THEN 'other' ELSE s.carrier END AS carrier_code
FROM outbound AS o
LEFT JOIN "shop" AS s
    ON o.shop_code = s.shop_code
WHERE o.delivery_date = DATE('now')
ORDER BY s.groupx, o.shop_name ASC;

CREATE VIEW data_tool_outbound_include_today AS
SELECT
    i.shop_code,
    s.shop_name,
    i.note AS do_num,
    i.item_name AS note,
    i.box_qty AS box_qty,
    s.groupx,
    CASE WHEN s.carrier IS NULL OR TRIM(s.carrier) IN ('', '-') THEN 'other' ELSE s.carrier END AS carrier_code
FROM outbound_include AS i
LEFT JOIN "shop" AS s
    ON i.shop_code = s.shop_code
WHERE i.dely_date = DATE('now')
ORDER BY s.groupx, i.shop_code, s.shop_name ASC;

CREATE VIEW data_tool_pullback_today AS
SELECT
    p.to_shop AS shop_code,
    s.shop_name,
    '-' AS do_num,
    'zLCNB' AS note,
    SUM(p.box_qty) AS box_qty,
    s.groupx,
    CASE WHEN s.carrier IS NULL OR TRIM(s.carrier) IN ('', '-') THEN 'other' ELSE s.carrier END AS carrier_code
FROM pullback AS p
LEFT JOIN "shop" AS s
    ON p.to_shop = s.shop_code
WHERE p.pullback_date = DATE('now')
  AND p.to_shop NOT LIKE '%' || (SELECT main_site FROM site_info) || '%'
  AND p.to_shop NOT LIKE '%' || IFNULL((SELECT taras_site FROM site_info), '~') || '%'
GROUP BY p.to_shop, s.shop_name, s.groupx, s.carrier
ORDER BY s.groupx, p.to_shop, s.shop_name ASC;

CREATE VIEW data_tool_inbound_online AS
SELECT
CASE 
    WHEN brand_name = 'Charles & Keith' THEN 'CK'
    ELSE brand_name
END AS brand,
shop_name AS name,
box_qty AS box,
input_standard AS product,
input_taras_defect AS taras,
input_paper_bag AS paper,
input_visual_merchandising AS vmr,
input_type AS Loai,
arrival_date,
inbound_code
FROM inbound
WHERE current_action IS NULL AND region <> 'CONT'
ORDER BY shop_name;

CREATE VIEW data_tool_outbound_report AS
SELECT
	id,
	delivery_date,
	post_date,
    CASE
    WHEN post_date IS NOT NULL THEN 'posted'
    ELSE 'post null'
    END AS "check",
	checklist,
	brand_name,
	shop_code,
    shop_name,
    region,
    stock_transfer_order_num as PO_num,
    delivery_order_num as DO_num,
    note as type,
    box_qty,
    NULLIF(product_qty, 0) as product_qty,
	NULLIF(paper_bag_qty, 0) as paper_qty,
    order_qty
    FROM outbound
	WHERE delivery_date = date('now')
	ORDER BY shop_code ASC;

CREATE VIEW data_tool_inbound_report AS
SELECT
shop_code,
shop_name,
brand_name,
region,
box_qty,
NULLIF(input_standard, 0) as product_qty,
NULLIF(input_taras_defect, 0) as taras_qty,
NULLIF(input_paper_bag, 0) as paper_qty,
NULLIF(input_visual_merchandising, 0) as vm_qty,
input_type,
status,
delivery_order_num as DO_num,
good_issue_date as GI_date,
arrival_date,
good_receipt_date as GR_date,
note
FROM inbound
WHERE good_receipt_date is null AND region <> 'CONT';

CREATE VIEW vw_zdata_item_list AS
SELECT
    e.id,
    e.Brand_name AS brand_name,
    e.Style_Code AS style_code,
    e.Variant AS variant,
    e.Base_Unit_of_Measure AS unit,
    e.Barcode AS barcode,
    e.Color_Description AS color,
    e.Size AS sizes,
    CAST(REPLACE(e.Full_Price, ',', '') AS REAL) AS full_price,
    CAST(REPLACE(e.Markdown_Price_1, ',', '') AS REAL) AS markdown_price,
    CASE
        WHEN substr(CAST(e.Variant AS TEXT), 1, 2) = '40'
            THEN z.type
        ELSE t.type
    END AS type,
    e.Style_Code || ' ; ' ||
    COALESCE(e.Color_Description, '-') || ' ; ' ||
    COALESCE(e.Size, '-') AS item_full_name,
    CASE
        WHEN substr(CAST(e.Variant AS TEXT), 1, 2) = '40'
            THEN z.type
        ELSE t.kind
    END AS kind
FROM item_export e
LEFT JOIN item_type t
    ON substr(CAST(e.Variant AS TEXT), 1, 2) = t.variant_prefix
    AND substr(CAST(e.Variant AS TEXT), 1, 2) <> '40'
LEFT JOIN item_zsta z
    ON CAST(e.Variant AS TEXT) = CAST(z.variant AS TEXT);

CREATE VIEW vw_zdata_count_item_by_brand AS
SELECT
	b.brand_code, 
	b.brand_name,
	COUNT(*) AS total_rows
FROM item_list i
JOIN brand b ON i.brand_name = b.brand_name
GROUP BY b.brand_code, b.brand_name;

CREATE VIEW vw_zdata_zsta_list AS
SELECT
i.barcode AS Barcode,
i.variant AS Variant,
i.type AS LOẠI
FROM item_zsta i;

CREATE VIEW data_tool_employee_list AS
SELECT
	id,
    employee_full_name,
    employee_code
FROM employee
WHERE end_date IS NULL AND main_site_code = (SELECT main_site FROM site_info) And is_direct_labor = 1;

CREATE VIEW data_tool_web_app_login AS
SELECT employee_code      AS username,
       employee_full_name AS display_name,
       phone_number
FROM employee
WHERE end_date IS NULL AND main_site_code = (SELECT main_site FROM site_info)
  AND employee_code IS NOT NULL AND TRIM(employee_code) <> '';

CREATE VIEW data_tool_shop_code_map AS
SELECT g.shop_code   AS sap_code,
       b.brand_code  AS brand_code,
       (SELECT s.shop_code
        FROM shop s
        WHERE s.shop_code = TRIM(bs.prefix) || ' ' || g.shop_code
          AND COALESCE(TRIM(bs.prefix), '') NOT IN ('', '-')) AS resolved_code
FROM shop g
CROSS JOIN brand b
LEFT JOIN "brand_info" bs ON bs.brand_code = b.brand_code
WHERE g.is_generic = 1
  AND b.is_active = 1;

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

CREATE VIEW data_tool_pda_phone_num AS
SELECT
    COALESCE(e.employee_full_name, p.assigned_user_name)    AS NV,
    p.phone_number                                          AS pda_phone_number
FROM pda_devices AS p
LEFT JOIN employee AS e
       ON e.employee_code = p.assigned_to
WHERE p.assigned_to <> '-'
  AND p.phone_number <> '-'
  AND (e.end_date IS NULL OR e.end_date > date('now', 'localtime'))
ORDER BY NV;

CREATE VIEW IF NOT EXISTS data_tool_brand_section_code AS
SELECT TRIM(section_code) AS section_code, brand_code, brand_name, goods_type
FROM (
    SELECT multi_type AS section_code, brand_code, brand_name, 'multi' AS goods_type FROM brand_section
    UNION ALL SELECT shoe AS section_code, brand_code, brand_name, 'shoe' AS goods_type FROM brand_section
    UNION ALL SELECT bag AS section_code, brand_code, brand_name, 'bag' AS goods_type FROM brand_section
    UNION ALL SELECT wallet AS section_code, brand_code, brand_name, 'wallet' AS goods_type FROM brand_section
    UNION ALL SELECT vmr AS section_code, brand_code, brand_name, 'vmr' AS goods_type FROM brand_section
    UNION ALL SELECT sandal AS section_code, brand_code, brand_name, 'sandal' AS goods_type FROM brand_section
    UNION ALL SELECT uniform AS section_code, brand_code, brand_name, 'uniform' AS goods_type FROM brand_section
    UNION ALL SELECT gwp AS section_code, brand_code, brand_name, 'gwp' AS goods_type FROM brand_section
    UNION ALL SELECT paper_bag AS section_code, brand_code, brand_name, 'paper_bag' AS goods_type FROM brand_section
    UNION ALL SELECT clothes AS section_code, brand_code, brand_name, 'clothes' AS goods_type FROM brand_section
    UNION ALL SELECT strap AS section_code, brand_code, brand_name, 'strap' AS goods_type FROM brand_section
)
WHERE section_code IS NOT NULL AND TRIM(section_code) NOT IN ('', '-');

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

 CREATE VIEW data_tool_brand_section_code AS
 SELECT c.section_code, c.brand_code, COALESCE(b.brand_name, '-') AS brand_name, c.type_code AS goods_type
 FROM brand_section_code c LEFT JOIN brand b ON b.brand_code = c.brand_code;