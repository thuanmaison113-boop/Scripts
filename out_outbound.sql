SELECT
o.post_date,
o.box_qty,
o.product_qty as hàng_hóa,
o.paper_bag_qty,
o.delivery_order_num as DO ,
o.transfer_order_num as TO_,
o.picking_list_qty,
o.order_qty,
o.delivery_date as date,
o.shop_name,
o.shop_code,
o.e_invoice,
O.stock_transfer_order_num ,
o.note2 ,
o.passed_qc_qty ,
o.failed_qc_qty, 
id
FROM outbound o
where o.transfer_order_num in (
--where delivery_order_num in (
2000217608,
2000217620,
2000217626,
2000217610









);

