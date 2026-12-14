SELECT
id,
brand_name AS brand,
shop_code as code,
shop_name AS shop,
current_action AS action,
good_receipt_date as GRdate,
put_away_bin AS Bin,
input_type AS loại,
box_qty,
input_standard,
input_paper_bag,
input_taras_defect,
transfer_order_quality_issue AS TO_QI,
substandard_qty AS QI_Qty,
transfer_order_shortage AS TO_lost,
shortage_qty AS lost_qty,
purchase_order_num AS STO,
delivery_order_num AS DO,
shop_name AS shop,
good_issue_date AS send_date,
arrival_date
FROM inbound  
WHERE purchase_order_num IN (
4700544477,
4700544529,
4700546069,
4700546160,
4700546193,
4700546338



);

