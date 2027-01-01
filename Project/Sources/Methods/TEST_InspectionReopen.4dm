MESSAGES OFF
var $checks : Collection
var $service : cs.InspectionService
var $vehicle : cs.VehiclesEntity
var $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$service:=cs.InspectionService.new()
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-203")[0]
TEST_Check($checks; "deadline history survives reopen"; ds.InspectionRequirements.query("vehicleID = :1 and kind = :2"; $vehicle.ID; "Statutory").length=2)
TEST_Check($checks; "passing inspection still clears deadline after reopen"; $service.blockingMessage($vehicle.ID)="")
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/inspection-reopen-report.json").setText(JSON Stringify($report; *))
QUIT 4D
