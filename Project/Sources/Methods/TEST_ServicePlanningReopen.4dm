MESSAGES OFF
var $checks : Collection
var $vehicle : cs.VehiclesEntity
var $plans : cs.ServicePlansSelection
var $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$plans:=ds.ServicePlans.query("vehicleID = :1"; $vehicle.ID).orderBy("ID")
TEST_Check($checks; "plan history survives restart"; ($plans.length=2) & ($plans[0].state="Superseded") & ($plans[1].state="Completed"))
TEST_Check($checks; "completion evidence and thresholds survive restart"; ($plans[1].completionService.reference="service completed") & ($plans[1].baselineService.verified) & ($plans[1].dueDistance>0) & ($plans[1].dueHours>0))
TEST_Check($checks; "service job and started audit survive restart"; ($plans[1].job.state="Closed") & ($plans[1].started) & ($plans[1].startedBy=Current system user) & (ds.JobTasks.query("jobID = :1 and state = :2"; $plans[1].jobID; "Completed").length=3))
TEST_Check($checks; "reserved issue and cancellation survive restart"; (ds.Reservations.query("operationID = :1 and state = :2"; "service-reservation"; "Consumed").length=1) & (ds.Reservations.query("operationID = :1 and state = :2"; "cancel-service-reservation"; "Cancelled").length=1))
TEST_Check($checks; "active reservation survives restart"; ds.Reservations.query("operationID = :1 and state = :2"; "persist-active-reservation"; "Reserved").length=1)
TEST_Check($checks; "cancellation reason survives restart"; ds.ServicePlans.query("state = :1 and cancelReason = :2"; "Cancelled"; "Vehicle retired").length=1)
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/service-planning-reopen-report.json").setText(JSON Stringify($report; *))
QUIT 4D
