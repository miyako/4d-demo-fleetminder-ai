MESSAGES OFF
var $checks : Collection
var $defects : cs.DefectService
var $inventory : cs.InventoryService
var $costs : cs.JobCostService
var $vehicle : cs.VehiclesEntity
var $job : cs.JobsEntity
var $part : cs.PartsEntity
var $task : cs.JobTasksEntity
var $reservation : cs.ReservationsEntity
var $result; $status; $report : Object
var $i; $j : Integer
var $longOutcome; $path : Text
var $allPass : Boolean
$checks:=New collection()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$defects:=cs.DefectService.new()
$result:=$defects.reportCritical($vehicle.ID; "Pagination fixture brake defect"; $vehicle.odometer)
TEST_Check($checks; "job created"; $result.ok)
$job:=ds.Jobs.query("vehicleID = :1"; $vehicle.ID)[0]
$longOutcome:=""
For ($j; 1; 3)
	$longOutcome:=$longOutcome+"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW "
End for
$longOutcome:=$longOutcome+"部品部品部品部品部品部品部品部品部品部品 ENDMARKER"
For ($i; 1; 12)
	$task:=ds.JobTasks.new()
	$task.jobID:=$job.ID
	$task.description:="Pagination task "+String($i)
	$task.state:="Completed"
	$task.outcome:=$longOutcome
	$task.completedBy:="Document tester"
	$task.completedOn:=Current date
	$status:=$task.save()
	TEST_Check($checks; "task fixture "+String($i)+" saved"; $status.success)
End for
$part:=ds.Parts.query("partCode = :1"; "BR-100")[0]
$inventory:=cs.InventoryService.new()
$result:=$inventory.issue($part.ID; $job.ID; 2; 500; "document-part")
TEST_Check($checks; "issued part saved"; $result.ok)
$costs:=cs.JobCostService.new()
$result:=$costs.record($job.ID; "Labour"; "Pagination labour"; 90; 5500; 0; "document-labour")
TEST_Check($checks; "labour saved"; $result.ok)
$reservation:=ds.Reservations.new()
$reservation.partID:=$part.ID
$reservation.jobID:=$job.ID
$reservation.quantity:=1
$reservation.state:="Consumed"
$reservation.operationID:="document-missing-cost"
$status:=$reservation.save()
TEST_Check($checks; "missing-cost fixture saved"; $status.success)
$path:=Folder("/PACKAGE/Data/").path+"detail-"+Generate UUID+".pdf"
$result:=DOC_WorkOrder($job.ID; $path)
TEST_Check($checks; "detailed work order exported"; $result.ok)
$result:=DOC_WorkOrder($job.ID; $path)
TEST_Check($checks; "existing work order not overwritten"; Not($result.ok))
$result:=DOC_WorkOrder(0; Folder("/PACKAGE/Data/").path+"invalid-"+Generate UUID+".pdf")
TEST_Check($checks; "missing job rejected"; Not($result.ok))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "workPath"; $path; "expectedOutcome"; $longOutcome; "timestamp"; Timestamp)
File("/PACKAGE/work-order-detail-report.json").setText(JSON Stringify($report; *))
QUIT 4D
