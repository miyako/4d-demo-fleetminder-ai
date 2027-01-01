MESSAGES OFF
var $checks : Collection
var $daily : cs.DailyCheckService
var $assignments : cs.AssignmentService
var $defects : cs.DefectService
var $minor : cs.DefectsEntity
var $vehicle : cs.VehiclesEntity
var $driver : cs.DriversEntity
var $check : cs.DailyChecksEntity
var $result; $report : Object
var $reading; $hours; $i : Integer
var $allPass : Boolean
$checks:=New collection()
$daily:=cs.DailyCheckService.new()
$assignments:=cs.AssignmentService.new()
$defects:=cs.DefectService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$driver:=ds.Drivers.query("fullName = :1"; "Alex Morgan")[0]
$reading:=$vehicle.odometer
$hours:=$vehicle.engineHours
$result:=$daily.record($vehicle.ID; $driver.ID; "Pass"; "Walkaround complete"; "PHOTO-1"; $reading+5; $hours+1)
TEST_Check($checks; "passing check records both meters"; $result.ok & (ds.Vehicles.get($vehicle.ID).odometer=($reading+5)) & (ds.Vehicles.get($vehicle.ID).engineHours=($hours+1)))
$check:=ds.DailyChecks.all()[0]
TEST_Check($checks; "check retains driver, attachment and hours"; ($check.driverID=$driver.ID) & ($check.attachmentRef="PHOTO-1") & ($check.engineHours=($hours+1)))
$result:=$daily.record($vehicle.ID; $driver.ID; "Concern"; "Lamp lens scratched"; ""; $reading+10; $hours+2)
TEST_Check($checks; "concern creates non-critical defect"; $result.ok & (ds.Defects.query("vehicleID = :1 and severity = :2"; $vehicle.ID; "Minor").length=1) & (ds.Vehicles.get($vehicle.ID).status="Available"))
$minor:=ds.Defects.query("vehicleID = :1 and severity = :2"; $vehicle.ID; "Minor")[0]
$result:=$defects.resolveMinor($minor.ID; "")
TEST_Check($checks; "minor resolution requires note"; Not($result.ok))
$result:=$defects.resolveMinor($minor.ID; "Lens replaced")
TEST_Check($checks; "minor resolution records sign-off"; $result.ok & (ds.Defects.get($minor.ID).resolution="Lens replaced") & (ds.Defects.get($minor.ID).resolvedBy=Current system user))
$result:=$defects.resolveMinor($minor.ID; "Overwrite")
TEST_Check($checks; "minor resolution cannot be overwritten"; Not($result.ok) & (ds.Defects.get($minor.ID).resolution="Lens replaced"))
$result:=$daily.record($vehicle.ID; $driver.ID; "Pass"; "Invalid reading"; ""; $reading; $hours+2)
TEST_Check($checks; "backward reading rejects entire check"; Not($result.ok) & (ds.DailyChecks.all().length=2))
$result:=$daily.record($vehicle.ID; $driver.ID; "Pass"; "Invalid hours"; ""; $reading+10; $hours+1)
TEST_Check($checks; "backward hours reject entire check"; Not($result.ok) & (ds.DailyChecks.all().length=2) & (ds.Vehicles.get($vehicle.ID).engineHours=($hours+2)))
$result:=$assignments.assign($vehicle.ID; $driver.ID; "Daily check route"; "Waste"; "Morning"; 0)
TEST_Check($checks; "route assigned"; $result.ok)
$result:=$daily.record($vehicle.ID; $driver.ID; "Critical"; "Brake defect"; "PHOTO-2"; $reading+15; $hours+3)
TEST_Check($checks; "critical check applies safety hold and records hours"; $result.ok & (ds.Vehicles.get($vehicle.ID).status="Safety hold") & (ds.Vehicles.get($vehicle.ID).engineHours=($hours+3)) & (ds.Jobs.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Open").length=1))
TEST_Check($checks; "critical check interrupts route"; (ds.Assignments.query("route = :1 and state = :2"; "Daily check route"; "Interrupted").length=1))
$result:=$daily.record($vehicle.ID; $driver.ID; "Critical"; "Additional defect"; ""; $reading+20; $hours+4)
TEST_Check($checks; "additional critical check on hold creates another job"; $result.ok & (ds.DailyChecks.all().length=4) & (ds.Jobs.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Open").length=2) & (ds.Vehicles.get($vehicle.ID).odometer=($reading+20)))
$result:=$daily.record($vehicle.ID; $driver.ID; "Critical"; "Additional defect"; ""; $reading+20; $hours+5)
TEST_Check($checks; "duplicate critical check rolls back its record and hours"; Not($result.ok) & (ds.DailyChecks.all().length=4) & (ds.Vehicles.get($vehicle.ID).engineHours=($hours+4)))
TEST_Check($checks; "daily check meter history retained"; (ds.MeterEvents.query("vehicleID = :1 and source = :2"; $vehicle.ID; "Daily check").length=2))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/daily-check-report.json").setText(JSON Stringify($report; *))
QUIT 4D
