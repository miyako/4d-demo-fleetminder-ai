MESSAGES OFF
var $checks : Collection
var $inspections : cs.InspectionService
var $assignments : cs.AssignmentService
var $workshop : cs.WorkshopService
var $release : cs.ReleaseService
var $vehicle; $other; $scheduled : cs.VehiclesEntity
var $driver : cs.DriversEntity
var $job : cs.JobsEntity
var $tasks : cs.JobTasksSelection
var $result; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$inspections:=cs.InspectionService.new()
$assignments:=cs.AssignmentService.new()
$workshop:=cs.WorkshopService.new()
$release:=cs.ReleaseService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$other:=ds.Vehicles.query("assetCode = :1"; "WB-102")[0]
$driver:=ds.Drivers.query("fullName = :1"; "Alex Morgan")[0]
$result:=$assignments.assign($vehicle.ID; $driver.ID; "Inspection test route")
TEST_Check($checks; "route assigned"; $result.ok)
$result:=$inspections.record($vehicle.ID; "Annual"; Current date; Current date+30; "Fail"; "inspection-failure")
TEST_Check($checks; "failed inspection recorded"; $result.ok)
TEST_Check($checks; "failed inspection holds vehicle and interrupts route"; (ds.Vehicles.get($vehicle.ID).status="Safety hold") & (ds.Assignments.query("route = :1 and state = :2"; "Inspection test route"; "Interrupted").length=1))
TEST_Check($checks; "failed inspection creates defect and job"; (ds.Defects.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Open").length=1) & (ds.Jobs.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Open").length=1))
$job:=ds.Jobs.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Open")[0]
$tasks:=ds.JobTasks.query("jobID = :1"; $job.ID)
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Repair and check complete")
	TEST_Check($checks; "inspection job task completed"; $result.ok)
End for
$result:=$release.release($job.ID; "Release attempt")
TEST_Check($checks; "failed inspection blocks release"; Not($result.ok) & (ds.Vehicles.get($vehicle.ID).status="Safety hold"))
$result:=$inspections.record($vehicle.ID; "Annual"; Current date; Current date+365; "Pass"; "inspection-retest")
TEST_Check($checks; "passing retest recorded"; $result.ok)
$result:=$release.release($job.ID; "Retest passed")
TEST_Check($checks; "passing retest permits signed release"; $result.ok & (ds.Vehicles.get($vehicle.ID).status="Available"))
$result:=$inspections.record($other.ID; "Annual"; Current date-3; Current date-1; "Pass"; "expired")
TEST_Check($checks; "overdue inspection recorded"; $result.ok)
$result:=$assignments.assign($other.ID; $driver.ID; "Overdue test")
TEST_Check($checks; "overdue inspection blocks assignment"; Not($result.ok) & (ds.Assignments.query("route = :1"; "Overdue test").length=0))
$result:=$inspections.record($other.ID; "Annual"; Current date; Current date+365; "Pass"; "current")
TEST_Check($checks; "current inspection recorded"; $result.ok)
$result:=$inspections.record($other.ID; "Annual"; Current date-2; Current date-1; "Fail"; "historical")
TEST_Check($checks; "historical failure does not replace newer pass"; $result.ok & (ds.Vehicles.get($other.ID).status="Available"))
$result:=$assignments.assign($other.ID; $driver.ID; "Current inspection test")
TEST_Check($checks; "current passing inspection permits assignment"; $result.ok)
$scheduled:=ds.Vehicles.query("assetCode = :1"; "WB-203")[0]
$result:=$inspections.setRequirement($scheduled.ID; "Statutory"; Current date-1; "Known deadline")
TEST_Check($checks; "deadline registered without a prior inspection"; $result.ok & (ds.Inspections.query("vehicleID = :1 and kind = :2"; $scheduled.ID; "Statutory").length=0))
$result:=$assignments.assign($scheduled.ID; $driver.ID; "Missing inspection test")
TEST_Check($checks; "overdue registered deadline blocks dispatch"; Not($result.ok) & ($inspections.blockingMessage($scheduled.ID)#""))
TEST_Check($checks; "registered deadline appears on calendar"; $inspections.calendar().query("vehicleID = :1 and kind = :2 and outcome = :3"; $scheduled.ID; "Statutory"; "Required").length=1)
$result:=$inspections.record($scheduled.ID; "Statutory"; Current date-2; Current date+365; "Pass"; "older-result")
TEST_Check($checks; "historical pass cannot advance a newly registered deadline"; $result.ok & ($inspections.blockingMessage($scheduled.ID)#""))
$result:=$inspections.record($scheduled.ID; "Statutory"; Current date; Current date+365; "Pass"; "new-result")
TEST_Check($checks; "passing inspection advances deadline"; $result.ok & ($inspections.blockingMessage($scheduled.ID)="") & (ds.InspectionRequirements.query("vehicleID = :1 and kind = :2"; $scheduled.ID; "Statutory").length=2))
$result:=$inspections.setRequirement($scheduled.ID; ""; Current date; "Invalid")
TEST_Check($checks; "invalid deadline is rejected"; Not($result.ok))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/inspection-report.json").setText(JSON Stringify($report; *))
QUIT 4D
