MESSAGES OFF
var $checks : Collection
var $vehicle : cs.VehiclesEntity
var $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
TEST_Check($checks; "both defects remain resolved"; ds.Defects.query("vehicleID = :1 and severity = :2 and state = :3"; $vehicle.ID; "Critical"; "Resolved").length=2)
TEST_Check($checks; "both jobs and sign-offs persist"; (ds.Jobs.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Closed").length=2) & (ds.ReleaseEvents.all().length=2))
TEST_Check($checks; "vehicle remains available"; $vehicle.status="Available")
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/multiple-defects-reopen-report.json").setText(JSON Stringify($report; *))
QUIT 4D
