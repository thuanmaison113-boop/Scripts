SELECT "table", parent, COUNT(*) AS bad_rows
FROM pragma_foreign_key_check
WHERE "table" IN ('pullback', 'outbound_include', 'outbound_groupx')
GROUP BY "table", parent;