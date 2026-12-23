Select * from inbound -- INBOUND BY SHOP CODE
Where shop_code like '1060'
and inbound.input_taras_defect = 0 order by id desc;

select *
from outbound
where shop_code = '1158'
order by id desc



SELECT *
FROM outbound
WHERE stock_transfer_order_num IN (
4700549222
)


SELECT *
FROM outbound
WHERE delivery_order_num in (
80250281
)

select *
from defect
where purchase_order_num = 4700544285


select *
from inbound
where purchase_order_num in (
4700550987
)

select *
from inbound
where delivery_order_num in (
1000558283
)

select *
from outbound
where id = 66011


SELECT * FROM defect d -- DEFECT BY SHOP CODE
INNER JOIN inbound i ON d.purchase_order_num = i.purchase_order_num
WHERE i.shop_code = '1060' ORDER BY d.id DESC;


SELECT * FROM defect
where barcode in (
8887049393957



)


SELECT * FROM defect
where artical in (
100230485001

)



select * from defect -- defect by style code1 
where style_code = "PW1-66220039"
order by id desc




select * from item_list-- item list by style code
where style_code = "CK1-70920211"


