MESSAGES OFF
var $checks : Collection
var $defects : cs.DefectService
var $scheduler : cs.ScheduleService
var $vehicle1; $vehicle2 : cs.VehiclesEntity
var $job1; $job2 : cs.JobsEntity
var $bay1; $bay2 : cs.BaysEntity
var $mechanic1; $mechanic2 : cs.MechanicsEntity
var $event : cs.BookingEventsEntity
var $estimates : cs.JobEstimatesSelection
var $status : Object
var $result; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$defects:=cs.DefectService.new()
$scheduler:=cs.ScheduleService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle1:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$vehicle2:=ds.Vehicles.query("assetCode = :1"; "WB-102")[0]
$result:=$defects.reportCritical($vehicle1.ID; "First job"; $vehicle1.odometer)
TEST_Check($checks; "first job created"; $result.ok)
$result:=$defects.reportCritical($vehicle2.ID; "Second job"; $vehicle2.odometer)
TEST_Check($checks; "second job created"; $result.ok)
$job1:=ds.Jobs.query("vehicleID = :1"; $vehicle1.ID)[0]
$job2:=ds.Jobs.query("vehicleID = :1"; $vehicle2.ID)[0]
$bay1:=ds.Bays.query("name = :1"; "Bay 1")[0]
$bay2:=ds.Bays.query("name = :1"; "Bay 2")[0]
$mechanic1:=ds.Mechanics.query("name = :1"; "Charlie James")[0]
$mechanic2:=ds.Mechanics.query("name = :1"; "Drew Wilson")[0]
$result:=$scheduler.book($job1.ID; $bay1.ID; $mechanic1.ID; Current date)
TEST_Check($checks; "first booking records history"; $result.ok & (ds.BookingEvents.all().length=1))
$result:=$scheduler.book($job2.ID; $bay2.ID; $mechanic2.ID; Current date)
TEST_Check($checks; "second booking created"; $result.ok)
$result:=$scheduler.reschedule($job1.ID; $bay2.ID; $mechanic1.ID; Current date)
TEST_Check($checks; "reschedule rejects bay conflict"; Not($result.ok) & (ds.BookingEvents.all().length=2))
$result:=$scheduler.reschedule($job1.ID; $bay1.ID; $mechanic1.ID; Current date+1)
TEST_Check($checks; "reschedule succeeds"; $result.ok & (ds.BookingEvents.all().length=3))
$event:=ds.BookingEvents.query("kind = :1"; "Rescheduled")[0]
TEST_Check($checks; "reschedule retains old and new date"; ($event.oldDate=Current date) & ($event.newDate=(Current date+1)) & ($event.oldBayID=$bay1.ID) & ($event.newBayID=$bay1.ID))
$result:=$scheduler.reschedule($job1.ID; $bay1.ID; $mechanic1.ID; Current date+1)
TEST_Check($checks; "same reschedule is idempotent"; $result.ok & (ds.BookingEvents.all().length=3))
$result:=$scheduler.cancel($job1.ID)
TEST_Check($checks; "cancellation releases resources with history"; $result.ok & (ds.BookingEvents.all().length=4) & (ds.Bookings.query("jobID = :1 and state = :2"; $job1.ID; "Booked").length=0))
$result:=$scheduler.book($job1.ID; $bay1.ID; $mechanic1.ID; Current date)
TEST_Check($checks; "cancelled job can be rebooked"; $result.ok & (ds.Bookings.query("jobID = :1 and state = :2"; $job1.ID; "Booked").length=1) & (ds.BookingEvents.all().length=5))
$result:=$scheduler.estimate($job1.ID; Current date-1; "Invalid")
TEST_Check($checks; "past completion estimate rejected"; Not($result.ok) & (ds.JobEstimates.all().length=0))
$result:=$scheduler.estimate($job1.ID; Current date+2; "")
TEST_Check($checks; "completion estimate requires reason"; Not($result.ok) & (ds.JobEstimates.all().length=0))
$result:=$scheduler.estimate($job1.ID; Current date+2; "Parts expected")
TEST_Check($checks; "completion estimate recorded"; $result.ok & (ds.JobEstimates.all().length=1))
$result:=$scheduler.estimate($job1.ID; Current date+2; "Parts expected")
TEST_Check($checks; "completion estimate retry is idempotent"; $result.ok & (ds.JobEstimates.all().length=1))
$result:=$scheduler.estimate($job1.ID; Current date+3; "Specialist availability")
$estimates:=ds.JobEstimates.query("jobID = :1"; $job1.ID).orderBy("ID")
TEST_Check($checks; "revision preserves both estimates"; $result.ok & ($estimates.length=2) & ($estimates[0].completionOn=(Current date+2)) & ($estimates[1].completionOn=(Current date+3)) & ($estimates[1].reason="Specialist availability") & ($estimates[1].recordedBy=Current system user))
$job2.state:="Closed"
$status:=$job2.save()
$result:=$scheduler.estimate($job2.ID; Current date+2; "Closed job")
TEST_Check($checks; "closed job rejects estimate"; $status.success & Not($result.ok) & (ds.JobEstimates.all().length=2))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/schedule-report.json").setText(JSON Stringify($report; *))
QUIT 4D
