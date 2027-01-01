MESSAGES OFF
var $checks : Collection
var $rows : Collection
var $maintenance : cs.MaintenanceService
var $vehicle; $other : cs.VehiclesEntity
var $role : cs.UserRolesEntity
var $plans : cs.ServicePlansSelection
var $plan : cs.ServicePlansEntity
var $result; $due; $status; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$maintenance:=cs.MaintenanceService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$due:=$maintenance.due($vehicle.ID; Current date)
$result:=$maintenance.plan($vehicle.ID; Current date-1; "Invalid")
TEST_Check($checks; "past plan rejected"; Not($result.ok) & (ds.ServicePlans.all().length=0))
$result:=$maintenance.plan($vehicle.ID; Current date+2; "")
TEST_Check($checks; "plan requires a reason"; Not($result.ok) & (ds.ServicePlans.all().length=0))
$role:=ds.UserRoles.query("systemUser = :1"; Current system user)[0]
$role.role:="Mechanic"
$status:=$role.save()
$result:=$maintenance.plan($vehicle.ID; Current date+2; "Routine")
TEST_Check($checks; "plan requires a supervisor"; $status.success & Not($result.ok) & (ds.ServicePlans.all().length=0))
$role.role:="Supervisor"
$status:=$role.save()
$result:=$maintenance.plan($vehicle.ID; Current date+2; "Routine")
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Planned")[0]
TEST_Check($checks; "plan snapshots verified service thresholds"; $status.success & $result.ok & ($plan.baselineServiceID=$due.serviceID) & ($plan.dueOn=$due.nextDate) & ($plan.dueDistance=$due.nextDistance) & ($plan.dueHours=$due.nextHours) & ($vehicle.status="Available"))
$rows:=PLANNER_Rows().query("vehicleID = :1"; $vehicle.ID)
TEST_Check($checks; "planner shows scheduled date"; ($rows.length=1) & ($rows[0].planned=String(Current date+2; "yyyy-MM-dd")))
$result:=$maintenance.plan($vehicle.ID; Current date+2; "Routine")
TEST_Check($checks; "identical plan retry is idempotent"; $result.ok & (ds.ServicePlans.all().length=1))
$result:=$maintenance.plan($vehicle.ID; Current date+3; "Revised")
$plans:=ds.ServicePlans.query("vehicleID = :1"; $vehicle.ID).orderBy("ID")
TEST_Check($checks; "revision preserves previous plan"; $result.ok & ($plans.length=2) & ($plans[0].state="Superseded") & ($plans[1].state="Planned") & ($plans[1].reason="Revised"))
$result:=$maintenance.recordVerified($vehicle.ID; Current date-1; $vehicle.odometer; $vehicle.engineHours; "historic service")
TEST_Check($checks; "backdated service does not complete new plan"; $result.ok & (ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Planned").length=1))
$result:=$maintenance.recordVerified($vehicle.ID; Current date; $vehicle.odometer; $vehicle.engineHours; "service completed")
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Completed")[0]
TEST_Check($checks; "verified service completes plan with evidence link"; $result.ok & ($plan.completionServiceID>0) & ($plan.completionService.reference="service completed") & (ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Planned").length=0))
$rows:=PLANNER_Rows().query("vehicleID = :1"; $vehicle.ID)
TEST_Check($checks; "completed plan clears scheduled date"; ($rows.length=1) & ($rows[0].planned="-"))
$other:=ds.Vehicles.query("assetCode = :1"; "WB-102")[0]
$result:=$maintenance.plan($other.ID; Current date+2; "Routine")
TEST_Check($checks; "another vehicle can be planned"; $result.ok)
$result:=$maintenance.cancelPlan($other.ID; "")
TEST_Check($checks; "cancellation requires a reason"; Not($result.ok) & (ds.ServicePlans.query("vehicleID = :1 and state = :2"; $other.ID; "Planned").length=1))
$result:=$maintenance.cancelPlan($other.ID; "Vehicle retired")
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $other.ID; "Cancelled")[0]
TEST_Check($checks; "cancellation records reason and actor"; $result.ok & ($plan.cancelReason="Vehicle retired") & ($plan.cancelledBy=Current system user))
$result:=$maintenance.cancelPlan($other.ID; "Again")
TEST_Check($checks; "cancellation cannot overwrite history"; Not($result.ok) & ($plan.cancelReason="Vehicle retired"))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/service-planning-report.json").setText(JSON Stringify($report; *))
QUIT 4D
