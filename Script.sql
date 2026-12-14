SELECT
id,
post_date as post,
main_vendor as sup,
order_date,
delivery_date,
shop_code as site,
box_qty as thùng,
product_qty as SL,
stock_transfer_order_num as PO,
delivery_order_num as DOs,
transfer_order_num as TOs,
note
FROM outbound
WHERE note LIKE '%defect%' AND post_date IS NULL
ORDER BY id DESC
LIMIT 10;