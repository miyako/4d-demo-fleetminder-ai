MESSAGES OFF
var $checks : Collection
var $defects : cs.DefectService
var $workshop : cs.WorkshopService
var $release : cs.ReleaseService
var $assignments : cs.AssignmentService
var $downtime : cs.DowntimeService
var $vehicle : cs.VehiclesEntity
var $driver : cs.DriversEntity
var $defect : cs.DefectsEntity
var $signoff : cs.ReleaseEventsEntity
var $jobs : cs.JobsSelection
var $tasks : cs.JobTasksSelection
var $rows : Collection
var $result; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$defects:=cs.DefectService.new()
$workshop:=cs.WorkshopService.new()
$release:=cs.ReleaseService.new()
$assignments:=cs.AssignmentService.new()
$downtime:=cs.DowntimeService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$driver:=ds.Drivers.query("fullName = :1"; "Alex Morgan")[0]
$result:=$defects.reportCritical($vehicle.ID; "Brake fault"; $vehicle.odometer)
TEST_Check($checks; "first critical defect recorded"; $result.ok)
$result:=$defects.reportCritical($vehicle.ID; "Steering fault"; $vehicle.odometer)
TEST_Check($checks; "second critical defect recorded while held"; $result.ok)
$jobs:=ds.Jobs.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Open").orderBy("ID")
TEST_Check($checks; "separate jobs created"; $jobs.length=2)
$defect:=ds.Defects.get($jobs[0].defectID)
$defect.reportedOn:=Current date-3
$result:=$defect.save()
TEST_Check($checks; "historical first hold established"; $result.success)
$defect:=ds.Defects.get($jobs[1].defectID)
$defect.reportedOn:=Current date-1
$result:=$defect.save()
TEST_Check($checks; "overlapping second hold established"; $result.success)
$rows:=$downtime.rows(Current date)
TEST_Check($checks; "overlapping holds count once"; ($rows.length=1) & ($rows[0].days=3))
$tasks:=ds.JobTasks.query("jobID = :1"; $jobs[0].ID)
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Work complete")
	TEST_Check($checks; "first job task completed"; $result.ok)
End for
$result:=$release.release($jobs[0].ID; "First job signed off")
TEST_Check($checks; "first job closes but hold remains"; $result.ok & (ds.Jobs.get($jobs[0].ID).state="Closed") & (ds.Vehicles.get($vehicle.ID).status="Safety hold"))
$rows:=$downtime.rows(Current date)
TEST_Check($checks; "hold remains open after partial sign-off"; ($rows.length=1) & ($rows[0].days=3) & ($rows[0].state="Open at report date"))
$result:=$assignments.assign($vehicle.ID; $driver.ID; "Premature route"; "Waste"; "Morning"; 0)
TEST_Check($checks; "remaining defect blocks assignment"; Not($result.ok))
$tasks:=ds.JobTasks.query("jobID = :1"; $jobs[1].ID)
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Work complete")
	TEST_Check($checks; "second job task completed"; $result.ok)
End for
$result:=$release.release($jobs[1].ID; "Second job signed off")
TEST_Check($checks; "last sign-off releases vehicle"; $result.ok & (ds.Vehicles.get($vehicle.ID).status="Available") & (ds.ReleaseEvents.all().length=2))
$rows:=$downtime.rows(Current date+2)
TEST_Check($checks; "combined hold ends at final sign-off"; ($rows.length=1) & ($rows[0].days=3) & ($rows[0].state="Released"))
$defect:=ds.Defects.get($jobs[0].defectID)
$defect.reportedOn:=Current date-10
$result:=$defect.save()
$signoff:=ds.ReleaseEvents.query("jobID = :1"; $jobs[0].ID)[0]
$signoff.releasedOn:=Current date-8
$result:=$signoff.save()
$defect:=ds.Defects.get($jobs[1].defectID)
$defect.reportedOn:=Current date-3
$result:=$defect.save()
$signoff:=ds.ReleaseEvents.query("jobID = :1"; $jobs[1].ID)[0]
$signoff.releasedOn:=Current date-1
$result:=$signoff.save()
$rows:=$downtime.rows(Current date)
TEST_Check($checks; "separate holds remain separate"; ($rows.length=2) & ($rows[0].days=2) & ($rows[1].days=2))
$rows:=$downtime.rows(Current date-2)
TEST_Check($checks; "historical as-of date clips an ongoing hold"; ($rows.length=2) & ($rows[1].days=1) & ($rows[1].state="Open at report date"))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/multiple-defects-report.json").setText(JSON Stringify($report; *))
QUIT 4D
