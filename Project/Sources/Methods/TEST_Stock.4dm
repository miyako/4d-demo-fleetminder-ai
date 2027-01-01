MESSAGES OFF
var $checks : Collection
var $inventory : cs.InventoryService
var $part : cs.PartsEntity
var $result; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$inventory:=cs.InventoryService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$result:=$inventory.registerPart("filter-test"; "Workshop filter")
TEST_Check($checks; "part registered"; $result.ok)
$part:=ds.Parts.query("partCode = :1"; "FILTER-TEST")[0]
TEST_Check($checks; "registered part starts at zero"; ($inventory.available($part.ID)=0))
$result:=$inventory.registerPart("FILTER-TEST"; "Duplicate")
TEST_Check($checks; "duplicate part code rejected"; Not($result.ok))
$result:=$inventory.receive($part.ID; 0; "DEL-1"; "receipt-test")
TEST_Check($checks; "nonpositive receipt rejected"; Not($result.ok) & ($inventory.available($part.ID)=0))
$result:=$inventory.receive($part.ID; 8; ""; "receipt-test")
TEST_Check($checks; "receipt requires reference"; Not($result.ok))
$result:=$inventory.receive($part.ID; 8; "DEL-1"; "receipt-test")
TEST_Check($checks; "receipt updates ledger"; $result.ok & ($inventory.available($part.ID)=8) & (ds.StockReceipts.all().length=1))
$result:=$inventory.receive($part.ID; 8; "DEL-1"; "receipt-test")
TEST_Check($checks; "receipt retry is idempotent"; $result.ok & ($inventory.available($part.ID)=8) & (ds.StockReceipts.all().length=1))
$result:=$inventory.receive($part.ID; 9; "DEL-1"; "receipt-test")
TEST_Check($checks; "reused receipt key cannot change quantity"; Not($result.ok) & ($inventory.available($part.ID)=8))
$result:=$inventory.receive($part.ID; 8; "DEL-2"; "receipt-test")
TEST_Check($checks; "reused receipt key cannot change reference"; Not($result.ok) & ($inventory.available($part.ID)=8))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/stock-report.json").setText(JSON Stringify($report; *))
QUIT 4D
