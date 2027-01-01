MESSAGES OFF
var $checks : Collection
var $vehicle : cs.VehiclesEntity
var $check : cs.DailyChecksEntity
var $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$check:=ds.DailyChecks.query("vehicleID = :1 and note = :2"; $vehicle.ID; "Additional defect")[0]
TEST_Check($checks; "critical check and hour snapshot survive restart"; ($check.outcome="Critical") & ($check.engineHours=$vehicle.engineHours) & ($vehicle.status="Safety hold"))
TEST_Check($checks; "rejected duplicate did not advance persisted hours"; ($vehicle.engineHours=2004) & (ds.DailyChecks.query("vehicleID = :1"; $vehicle.ID).length=4))
TEST_Check($checks; "critical meter event retains previous and new hours"; ds.MeterEvents.query("vehicleID = :1 and source = :2 and previousHours = :3 and engineHours = :4"; $vehicle.ID; "Defect"; 2003; 2004).length=1)
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/daily-check-reopen-report.json").setText(JSON Stringify($report; *))
QUIT 4D
