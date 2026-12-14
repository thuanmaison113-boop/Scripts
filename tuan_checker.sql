Select * from inbound -- INBOUND BY SHOP CODE
Where shop_code like '1039'
and inbound.input_taras_defect = 0 order by id desc;


SELECT *
FROM outbound
WHERE stock_transfer_order_num IN (
4500244709
)


SELECT *
FROM outbound
WHERE delivery_order_num in (
80248262,

)

select *
from defect
where purchase_order_num = 4700544285


select *
from inbound
where purchase_order_num in (
4700544477,
4700544529,
4700546069,
4700546160,
4700546193,
4700546338
)

select *
from outbound
where id = 65391


SELECT * FROM defect d -- DEFECT BY SHOP CODE
INNER JOIN inbound i ON d.purchase_order_num = i.purchase_order_num
WHERE i.shop_code = '1063' ORDER BY d.id DESC;


SELECT * FROM defect d  -- DEFECT BY BARCODE
where barcode = 1005115201327





select * from defect -- defect by style code1 
where style_code = "PM1-86380122"
order by id desc




select * from item_list-- item list by style code
where style_code = "CK1-70920211"


