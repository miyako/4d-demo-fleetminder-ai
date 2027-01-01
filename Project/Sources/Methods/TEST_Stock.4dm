MESSAGES OFF
var $checks : Collection
var $inventory : cs.InventoryService
var $part : cs.PartsEntity
var $role : cs.UserRolesEntity
var $vehicle : cs.VehiclesEntity
var $job : cs.JobsEntity
var $reservation : cs.ReservationsEntity
var $defects : cs.DefectService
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
$result:=$inventory.adjust($part.ID; -9; "Count correction"; "adjust-too-far")
TEST_Check($checks; "adjustment cannot make stock negative"; Not($result.ok) & ($inventory.available($part.ID)=8))
$result:=$inventory.adjust($part.ID; 1; ""; "adjust-no-reason")
TEST_Check($checks; "adjustment requires reason"; Not($result.ok))
$role:=ds.UserRoles.query("systemUser = :1"; Current system user)[0]
$role.role:="Mechanic"
$result:=$role.save()
$result:=$inventory.adjust($part.ID; 1; "Count correction"; "adjust-no-role")
TEST_Check($checks; "only demo supervisors can adjust stock"; Not($result.ok) & ($inventory.available($part.ID)=8))
$role.role:="Supervisor"
$result:=$role.save()
TEST_Check($checks; "demo supervisor restored"; $result.success)
$result:=$inventory.adjust($part.ID; 2; "Count correction"; "adjust-positive")
TEST_Check($checks; "positive adjustment updates ledger"; $result.ok & ($inventory.available($part.ID)=10))
$result:=$inventory.adjust($part.ID; 2; "Count correction"; "adjust-positive")
TEST_Check($checks; "adjustment retry is idempotent"; $result.ok & ($inventory.available($part.ID)=10) & (ds.StockAdjustments.all().length=1))
$result:=$inventory.adjust($part.ID; 3; "Count correction"; "adjust-positive")
TEST_Check($checks; "adjustment key rejects changed request"; Not($result.ok) & ($inventory.available($part.ID)=10))
$result:=$inventory.adjust($part.ID; -2; "Correct count"; "adjust-negative")
TEST_Check($checks; "negative adjustment updates ledger"; $result.ok & ($inventory.available($part.ID)=8))
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$defects:=cs.DefectService.new()
$result:=$defects.reportCritical($vehicle.ID; "Stock reservation test"; $vehicle.odometer)
$job:=ds.Jobs.query("vehicleID = :1"; $vehicle.ID)[0]
$reservation:=ds.Reservations.new()
$reservation.partID:=$part.ID
$reservation.jobID:=$job.ID
$reservation.quantity:=3
$reservation.state:="Reserved"
$reservation.operationID:="stock-test-reservation"
$result:=$reservation.save()
TEST_Check($checks; "test reservation reduces availability"; $result.success & ($inventory.available($part.ID)=5))
$result:=$inventory.adjust($part.ID; -6; "Count correction"; "adjust-reserved")
TEST_Check($checks; "adjustment cannot consume reserved stock"; Not($result.ok) & ($inventory.available($part.ID)=5))
$reservation.state:="Cancelled"
$result:=$reservation.save()
TEST_Check($checks; "test reservation cancelled"; $result.success & ($inventory.available($part.ID)=8))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/stock-report.json").setText(JSON Stringify($report; *))
QUIT 4D
