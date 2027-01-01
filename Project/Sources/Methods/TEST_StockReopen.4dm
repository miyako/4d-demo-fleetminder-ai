MESSAGES OFF
var $checks : Collection
var $inventory : cs.InventoryService
var $part : cs.PartsEntity
var $receipt : cs.StockReceiptsEntity
var $result; $report : Object
$checks:=New collection()
$inventory:=cs.InventoryService.new()
$part:=ds.Parts.query("partCode = :1"; "FILTER-TEST")[0]
$receipt:=ds.StockReceipts.query("operationID = :1"; "receipt-test")[0]
TEST_Check($checks; "stock receipt and reference persisted"; ($inventory.available($part.ID)=8) & ($receipt.reference="DEL-1"))
$result:=$inventory.receive($part.ID; 8; "DEL-1"; "receipt-test")
TEST_Check($checks; "receipt remains idempotent after reopen"; $result.ok & ($inventory.available($part.ID)=8) & (ds.StockReceipts.all().length=1))
TEST_Check($checks; "adjustment audit survives reopen"; ds.StockAdjustments.query("operationID = :1 and reason = :2"; "adjust-negative"; "Correct count").length=1)
$result:=$inventory.adjust($part.ID; -2; "Correct count"; "adjust-negative")
TEST_Check($checks; "adjustment remains idempotent after reopen"; $result.ok & ($inventory.available($part.ID)=8))
$report:=New object("checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/stock-reopen-report.json").setText(JSON Stringify($report; *))
QUIT 4D
