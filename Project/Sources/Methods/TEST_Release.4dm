MESSAGES OFF
var $checks : Collection
var $service : cs.ReleaseService
var $workshop : cs.WorkshopService
var $assignment : cs.AssignmentService
var $vehicle : cs.VehiclesEntity
var $job; $otherJob : cs.JobsEntity
var $role : cs.UserRolesEntity
var $tasks : cs.JobTasksSelection
var $driver : cs.DriversEntity
var $active : cs.AssignmentsEntity
var $defect : cs.DefectsEntity
var $downtime : cs.DowntimeService
var $rows : Collection
var $status; $result; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$service:=cs.ReleaseService.new()
$workshop:=cs.WorkshopService.new()
$assignment:=cs.AssignmentService.new()
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$job:=ds.Jobs.query("vehicleID = :1"; $vehicle.ID)[0]
$role:=ds.UserRoles.query("systemUser = :1"; Current system user)[0]
$role.role:="Mechanic"
$status:=$role.save()
$result:=$service.release($job.ID; "Ready")
TEST_Check($checks; "non-supervisor sign-off rejected"; $status.success & Not($result.ok) & (ds.ReleaseEvents.all().length=0))
$role.role:="Supervisor"
$status:=$role.save()
TEST_Check($checks; "supervisor restored"; $status.success)
$defect:=ds.Defects.get($job.defectID)
$defect.reportedOn:=Current date-3
$status:=$defect.save()
$downtime:=cs.DowntimeService.new()
$rows:=$downtime.rows(Current date)
TEST_Check($checks; "open safety-hold downtime calculated"; $status.success & ($rows.length=1) & ($rows[0].days=3))
$result:=$service.release($job.ID; "Ready")
TEST_Check($checks; "incomplete tasks block release"; Not($result.ok) & (ds.Vehicles.get($vehicle.ID).status="Safety hold"))
$tasks:=ds.JobTasks.query("jobID = :1 and state = :2"; $job.ID; "Pending").orderBy("ID")
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Check completed")
	TEST_Check($checks; "required task completed"; $result.ok)
End for
$result:=$service.release($job.ID; "")
TEST_Check($checks; "empty sign-off note rejected"; Not($result.ok))
$otherJob:=ds.Jobs.new()
$otherJob.vehicleID:=$vehicle.ID
$otherJob.defectID:=$job.defectID
$otherJob.state:="Open"
$otherJob.openedOn:=Current date
$otherJob.requiredSkill:="Safety"
$status:=$otherJob.save()
$result:=$service.release($job.ID; "Ready")
TEST_Check($checks; "another open job blocks release"; $status.success & Not($result.ok) & (ds.ReleaseEvents.all().length=0))
$status:=$otherJob.drop()
TEST_Check($checks; "temporary conflict removed"; $status.success)
$result:=$service.release($job.ID; "All checks passed")
TEST_Check($checks; "supervisor releases completed job"; $result.ok)
TEST_Check($checks; "release atomically resolves defect and job"; (ds.Vehicles.get($vehicle.ID).status="Available") & (ds.Jobs.get($job.ID).state="Closed") & (ds.Defects.get($job.defectID).state="Resolved"))
$rows:=$downtime.rows(Current date+2)
TEST_Check($checks; "closed downtime ends at sign-off"; ($rows.length=1) & ($rows[0].days=3))
TEST_Check($checks; "sign-off audit records OS identity"; (ds.ReleaseEvents.query("jobID = :1 and authorizer = :2"; $job.ID; Current system user).length=1))
TEST_Check($checks; "release frees booked capacity"; (ds.Bookings.query("jobID = :1 and state = :2"; $job.ID; "Closed").length=1) & (ds.Bookings.query("bayKey = :1"; String(Current date; "yyyy-MM-dd")+"/bay/1").length=0))
$result:=$service.release($job.ID; "Again")
TEST_Check($checks; "duplicate sign-off rejected"; Not($result.ok) & (ds.ReleaseEvents.all().length=1))
$driver:=ds.Drivers.query("fullName = :1"; "Priya Shah")[0]
$result:=$assignment.assign($vehicle.ID; $driver.ID; "Afternoon collection"; "Waste"; "Afternoon"; 0)
TEST_Check($checks; "released vehicle can be assigned"; $result.ok)
$active:=ds.Assignments.query("route = :1 and state = :2"; "North collection"; "Active")[0]
$result:=$assignment.complete($active.ID)
TEST_Check($checks; "completed route releases vehicle and driver"; $result.ok & (ds.Vehicles.query("assetCode = :1"; "WB-102")[0].status="Available") & (ds.Drivers.query("fullName = :1"; "Alex Morgan")[0].status="Available"))
$result:=$assignment.complete($active.ID)
TEST_Check($checks; "assignment completion cannot repeat"; Not($result.ok))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/release-report.json").setText(JSON Stringify($report; *))
QUIT 4D
