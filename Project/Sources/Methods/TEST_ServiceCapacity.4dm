MESSAGES OFF
var $checks : Collection
var $maintenance : cs.MaintenanceService
var $scheduler : cs.ScheduleService
var $defects : cs.DefectService
var $workshop : cs.WorkshopService
var $vehicle1; $vehicle2; $vehicle3; $vehicle4 : cs.VehiclesEntity
var $bay1; $bay2 : cs.BaysEntity
var $general; $safety : cs.MechanicsEntity
var $job : cs.JobsEntity
var $plan : cs.ServicePlansEntity
var $booking : cs.BookingsEntity
var $tasks : cs.JobTasksSelection
var $result; $status; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$maintenance:=cs.MaintenanceService.new()
$scheduler:=cs.ScheduleService.new()
$defects:=cs.DefectService.new()
$workshop:=cs.WorkshopService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle1:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$vehicle2:=ds.Vehicles.query("assetCode = :1"; "WB-102")[0]
$vehicle3:=ds.Vehicles.query("assetCode = :1"; "WB-203")[0]
$vehicle4:=ds.Vehicles.query("assetCode = :1"; "WB-204")[0]
$bay1:=ds.Bays.query("name = :1"; "Bay 1")[0]
$bay2:=ds.Bays.query("name = :1"; "Bay 2")[0]
$general:=ds.Mechanics.query("skill = :1"; "General")[0]
$safety:=ds.Mechanics.query("name = :1"; "Charlie James")[0]
$result:=$maintenance.plan($vehicle1.ID; Current date+1; "First service")
TEST_Check($checks; "first service planned"; $result.ok)
$result:=$scheduler.bookService($vehicle1.ID; $bay1.ID; $safety.ID)
TEST_Check($checks; "preventive service requires general skill"; Not($result.ok) & (ds.Bookings.all().length=0))
$result:=$scheduler.bookService($vehicle1.ID; $bay1.ID; $general.ID)
TEST_Check($checks; "service reserves shared capacity"; $result.ok & (ds.Bookings.query("state = :1"; "Booked").length=1))
$result:=$scheduler.bookService($vehicle1.ID; $bay1.ID; $general.ID)
TEST_Check($checks; "service booking retry is idempotent"; $result.ok & (ds.Bookings.all().length=1))
$result:=$maintenance.plan($vehicle2.ID; Current date+2; "Second service")
$result:=$scheduler.bookService($vehicle2.ID; $bay2.ID; $general.ID)
TEST_Check($checks; "multiple service bookings can coexist"; $result.ok & (ds.Bookings.query("state = :1"; "Booked").length=2))
$result:=$defects.reportCritical($vehicle3.ID; "Repair requiring bay"; $vehicle3.odometer)
$job:=ds.Jobs.query("vehicleID = :1 and state = :2"; $vehicle3.ID; "Open")[0]
$job.requiredSkill:="General"
$status:=$job.save()
$result:=$scheduler.book($job.ID; $bay2.ID; $general.ID; Current date+1)
TEST_Check($checks; "repair cannot reserve mechanic used by service"; $status.success & Not($result.ok))
$job.requiredSkill:="Safety"
$status:=$job.save()
$result:=$scheduler.book($job.ID; $bay1.ID; $safety.ID; Current date+1)
TEST_Check($checks; "repair cannot reserve bay used by service"; $status.success & Not($result.ok))
$result:=$scheduler.book($job.ID; $bay2.ID; $safety.ID; Current date+1)
TEST_Check($checks; "repair can reserve different bay"; $result.ok & (ds.Bookings.query("state = :1"; "Booked").length=3))
$result:=$maintenance.plan($vehicle4.ID; Current date+1; "Third service")
$result:=$scheduler.bookService($vehicle4.ID; $bay2.ID; $general.ID)
TEST_Check($checks; "service cannot reserve resources already in use"; Not($result.ok))
$result:=$scheduler.cancelService($vehicle1.ID)
TEST_Check($checks; "service booking cancellation frees capacity"; $result.ok & (ds.Bookings.query("bayKey = :1"; String(Current date+1; "yyyy-MM-dd")+"/bay/"+String($bay1.ID)).length=0))
$result:=$scheduler.bookService($vehicle4.ID; $bay2.ID; $general.ID)
TEST_Check($checks; "service cannot reserve bay used by a repair"; Not($result.ok) & (ds.Bookings.query("state = :1"; "Booked").length=2))
$result:=$scheduler.bookService($vehicle1.ID; $bay1.ID; $general.ID)
TEST_Check($checks; "cancelled service booking can be reused"; $result.ok & (ds.Bookings.query("state = :1"; "Booked").length=3))
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle1.ID; "Planned")[0]
$result:=$maintenance.plan($vehicle1.ID; Current date+3; "Revised")
TEST_Check($checks; "plan revision releases old capacity"; $result.ok & (ds.Bookings.query("servicePlanID = :1 and state = :2"; $plan.ID; "Cancelled").length=1))
$result:=$scheduler.bookService($vehicle1.ID; $bay1.ID; $general.ID)
TEST_Check($checks; "revised plan can reserve capacity"; $result.ok)
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle1.ID; "Planned")[0]
$result:=$maintenance.startService($vehicle1.ID)
$tasks:=ds.JobTasks.query("jobID = :1"; $plan.jobID)
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Completed")
End for
$result:=$maintenance.recordVerified($vehicle1.ID; Current date; $vehicle1.odometer; $vehicle1.engineHours; "service complete")
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle1.ID; "Completed")[0]
$booking:=ds.Bookings.query("servicePlanID = :1"; $plan.ID)[0]
TEST_Check($checks; "verified service closes booking atomically"; $result.ok & ($booking.state="Closed") & (ds.Bookings.query("bayKey = :1"; String(Current date+3; "yyyy-MM-dd")+"/bay/"+String($bay1.ID)).length=0))
$result:=$maintenance.cancelPlan($vehicle2.ID; "Cancelled service")
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle2.ID; "Cancelled")[0]
TEST_Check($checks; "plan cancellation releases booking"; $result.ok & (ds.Bookings.query("servicePlanID = :1 and state = :2"; $plan.ID; "Cancelled").length=1))
$result:=$scheduler.cancelService($vehicle3.ID)
TEST_Check($checks; "cancelling without a service plan reports an error"; Not($result.ok))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/service-capacity-report.json").setText(JSON Stringify($report; *))
QUIT 4D
