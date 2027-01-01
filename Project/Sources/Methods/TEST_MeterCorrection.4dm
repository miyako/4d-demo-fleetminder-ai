MESSAGES OFF
var $checks : Collection
var $meters : cs.MeterService
var $vehicle : cs.VehiclesEntity
var $role : cs.UserRolesEntity
var $event : cs.MeterEventsEntity
var $reading; $hours; $i : Integer
var $result; $status; $report : Object
var $allPass : Boolean
$checks:=New collection()
$meters:=cs.MeterService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$reading:=$vehicle.odometer
$hours:=$vehicle.engineHours
$result:=$meters.record($vehicle.ID; $reading-1; $hours; "Lower reading")
TEST_Check($checks; "ordinary reading cannot go backwards"; Not($result.ok) & (ds.Vehicles.get($vehicle.ID).odometer=$reading))
$role:=ds.UserRoles.query("systemUser = :1"; Current system user)[0]
$role.role:="Mechanic"
$status:=$role.save()
$result:=$meters.correct($vehicle.ID; $reading-1; $hours; "Transcription error")
TEST_Check($checks; "non-supervisor cannot correct"; $status.success & Not($result.ok) & (ds.MeterEvents.query("source = :1"; "Correction").length=0))
$role.role:="Supervisor"
$status:=$role.save()
TEST_Check($checks; "supervisor restored"; $status.success)
$result:=$meters.correct($vehicle.ID; -1; $hours; "Transcription error")
TEST_Check($checks; "negative correction rejected"; Not($result.ok))
$result:=$meters.correct($vehicle.ID; $reading-1; $hours; "")
TEST_Check($checks; "correction requires reason"; Not($result.ok))
$result:=$meters.correct($vehicle.ID; $reading-1; $hours-1; "Transcription error")
TEST_Check($checks; "supervisor correction changes readings"; $result.ok & (ds.Vehicles.get($vehicle.ID).odometer=($reading-1)) & (ds.Vehicles.get($vehicle.ID).engineHours=($hours-1)))
$event:=ds.MeterEvents.query("vehicleID = :1 and source = :2"; $vehicle.ID; "Correction")[0]
TEST_Check($checks; "correction retains before, after, reason and identity"; ($event.previousOdometer=$reading) & ($event.previousHours=$hours) & ($event.odometer=($reading-1)) & ($event.engineHours=($hours-1)) & ($event.note="Transcription error") & ($event.recordedBy=Current system user))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/meter-correction-report.json").setText(JSON Stringify($report; *))
QUIT 4D
