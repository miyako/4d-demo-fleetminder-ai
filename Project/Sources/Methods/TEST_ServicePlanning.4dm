MESSAGES OFF
var $checks : Collection
var $rows : Collection
var $maintenance : cs.MaintenanceService
var $workshop : cs.WorkshopService
var $inventory : cs.InventoryService
var $assignmentService : cs.AssignmentService
var $defects : cs.DefectService
var $release : cs.ReleaseService
var $inspections : cs.InspectionService
var $scheduler : cs.ScheduleService
var $vehicle; $other : cs.VehiclesEntity
var $driver : cs.DriversEntity
var $job; $repair : cs.JobsEntity
var $tasks : cs.JobTasksSelection
var $part : cs.PartsEntity
var $bay : cs.BaysEntity
var $mechanic : cs.MechanicsEntity
var $assignment : cs.AssignmentsEntity
var $reservation : cs.ReservationsEntity
var $role : cs.UserRolesEntity
var $plans : cs.ServicePlansSelection
var $plan : cs.ServicePlansEntity
var $result; $due; $status; $report : Object
var $workPath : Text
var $i; $available; $reservationID : Integer
var $allPass : Boolean
$checks:=New collection()
$maintenance:=cs.MaintenanceService.new()
$workshop:=cs.WorkshopService.new()
$inventory:=cs.InventoryService.new()
$assignmentService:=cs.AssignmentService.new()
$defects:=cs.DefectService.new()
$release:=cs.ReleaseService.new()
$inspections:=cs.InspectionService.new()
$scheduler:=cs.ScheduleService.new()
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
$job:=ds.Jobs.get($plan.jobID)
$tasks:=ds.JobTasks.query("jobID = :1"; $job.ID)
TEST_Check($checks; "plan creates a defect-free service job and tasks"; ($job.defect=Null) & ($job.state="Open") & ($tasks.length=3))
$bay:=ds.Bays.query("name = :1"; "Bay 1")[0]
$mechanic:=ds.Mechanics.query("skill = :1"; "General")[0]
$result:=$scheduler.book($job.ID; $bay.ID; $mechanic.ID; Current date+2)
TEST_Check($checks; "service job cannot bypass service capacity booking"; Not($result.ok) & (ds.Bookings.all().length=0))
$result:=$workshop.completeTask($tasks[0].ID; "Premature")
TEST_Check($checks; "service tasks require start"; Not($result.ok))
$part:=ds.Parts.query("partCode = :1"; "BR-100")[0]
$result:=$inventory.issue($part.ID; $job.ID; 1; 100; "service-before-start")
TEST_Check($checks; "parts issue requires start"; Not($result.ok))
$available:=$inventory.available($part.ID)
$result:=$inventory.reserve($part.ID; $job.ID; 2; "service-reservation")
$reservationID:=$result.reservationID
TEST_Check($checks; "parts can be reserved before service"; $result.ok & ($inventory.available($part.ID)=($available-2)))
$result:=$inventory.reserve($part.ID; $job.ID; 2; "service-reservation")
TEST_Check($checks; "reservation retry is idempotent"; $result.ok & ($result.reservationID=$reservationID) & ($inventory.available($part.ID)=($available-2)))
$result:=$inventory.reserve($part.ID; $job.ID; 3; "service-reservation")
TEST_Check($checks; "reservation key rejects changed quantity"; Not($result.ok))
$result:=$inventory.reserve($part.ID; $job.ID; $available; "service-overreserve")
TEST_Check($checks; "reservation cannot exceed available stock"; Not($result.ok))
$result:=$inventory.finishReservation($reservationID; "Issue"; 100)
TEST_Check($checks; "reserved issue requires service start"; Not($result.ok))
$driver:=ds.Drivers.query("fullName = :1"; "Alex Morgan")[0]
$result:=$assignmentService.assign($vehicle.ID; $driver.ID; "Service route"; "Waste"; "Morning"; 0)
TEST_Check($checks; "planned vehicle remains dispatchable"; $result.ok)
$result:=$maintenance.startService($vehicle.ID)
TEST_Check($checks; "active assignment prevents service start"; Not($result.ok))
$assignment:=ds.Assignments.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Active")[0]
$result:=$assignmentService.complete($assignment.ID)
TEST_Check($checks; "assignment can be completed before service"; $result.ok)
$rows:=PLANNER_Rows().query("vehicleID = :1"; $vehicle.ID)
TEST_Check($checks; "planner shows scheduled date"; ($rows.length=1) & ($rows[0].planned=String(Current date+2; "yyyy-MM-dd")))
$result:=$maintenance.plan($vehicle.ID; Current date+2; "Routine")
TEST_Check($checks; "identical plan retry is idempotent"; $result.ok & (ds.ServicePlans.all().length=1))
$result:=$maintenance.plan($vehicle.ID; Current date+3; "Revised")
$plans:=ds.ServicePlans.query("vehicleID = :1"; $vehicle.ID).orderBy("ID")
TEST_Check($checks; "revision preserves previous plan"; $result.ok & ($plans.length=2) & ($plans[0].state="Superseded") & ($plans[1].state="Planned") & ($plans[1].reason="Revised"))
TEST_Check($checks; "revision retains the same service job"; ($plans[0].jobID=$plans[1].jobID) & ($plans[1].jobID=$job.ID))
TEST_Check($checks; "revision retains reserved parts"; ds.Reservations.query("jobID = :1 and state = :2"; $job.ID; "Reserved").length=1)
$result:=$maintenance.recordVerified($vehicle.ID; Current date-1; $vehicle.odometer; $vehicle.engineHours; "historic service")
TEST_Check($checks; "backdated service does not complete new plan"; $result.ok & (ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Planned").length=1))
$result:=$maintenance.recordVerified($vehicle.ID; Current date; $vehicle.odometer; $vehicle.engineHours; "service completed")
TEST_Check($checks; "service cannot be verified before start"; Not($result.ok))
$result:=$maintenance.startService($vehicle.ID)
TEST_Check($checks; "service start takes vehicle out of duty"; $result.ok & (ds.Vehicles.get($vehicle.ID).status="Workshop"))
$result:=$assignmentService.assign($vehicle.ID; $driver.ID; "During service"; "Waste"; "Morning"; 0)
TEST_Check($checks; "service in progress blocks dispatch"; Not($result.ok))
$result:=$maintenance.startService($vehicle.ID)
TEST_Check($checks; "service start retry is idempotent"; $result.ok)
$result:=$maintenance.cancelPlan($vehicle.ID; "Cancel started")
TEST_Check($checks; "started service cannot be cancelled"; Not($result.ok))
$result:=$maintenance.plan($vehicle.ID; Current date+4; "Replan started")
TEST_Check($checks; "started service cannot be replanned"; Not($result.ok))
$result:=$maintenance.recordVerified($vehicle.ID; Current date; $vehicle.odometer; $vehicle.engineHours; "service completed")
TEST_Check($checks; "pending tasks prevent service verification"; Not($result.ok))
$result:=$inventory.issue($part.ID; $job.ID; 1; 100; "service-after-start")
TEST_Check($checks; "parts can be issued to service job"; $result.ok)
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Completed")
End for
$result:=$maintenance.recordVerified($vehicle.ID; Current date; $vehicle.odometer; $vehicle.engineHours; "service completed")
TEST_Check($checks; "reserved parts block service completion"; Not($result.ok))
$result:=$inventory.finishReservation($reservationID; "Issue"; 0)
TEST_Check($checks; "invalid issue cost leaves reservation and stock unchanged"; Not($result.ok) & (ds.Reservations.get($reservationID).state="Reserved") & ($inventory.available($part.ID)=($available-3)) & (ds.PartIssueCosts.query("reservationID = :1"; $reservationID).length=0))
$result:=$inventory.finishReservation($reservationID; "Issue"; 100)
TEST_Check($checks; "reserved parts issue without reducing availability twice"; $result.ok & ($inventory.available($part.ID)=($available-3)))
$result:=$inventory.finishReservation($reservationID; "Issue"; 100)
TEST_Check($checks; "reserved issue retry is idempotent"; $result.ok & (ds.StockMovements.query("reservationID = :1 and kind = :2"; $reservationID; "Issue").length=1))
$result:=$inventory.finishReservation($reservationID; "Issue"; 101)
TEST_Check($checks; "reserved issue retry rejects changed cost"; Not($result.ok))
$result:=$inventory.finishReservation($reservationID; "Cancel"; 0)
TEST_Check($checks; "consumed parts cannot be cancelled"; Not($result.ok))
$result:=$inspections.setRequirement($vehicle.ID; "Annual"; Current date-1; "Overdue test")
$result:=$maintenance.recordVerified($vehicle.ID; Current date; $vehicle.odometer; $vehicle.engineHours; "service completed")
TEST_Check($checks; "overdue inspection blocks service completion"; Not($result.ok) & (ds.Vehicles.get($vehicle.ID).status="Workshop"))
$result:=$inspections.record($vehicle.ID; "Annual"; Current date; Current date+30; "Pass"; "service-inspection")
TEST_Check($checks; "passing inspection clears service gate"; $result.ok)
$workPath:=Folder("/PACKAGE/Data/").path+"service-work-"+Generate UUID+".pdf"
$result:=DOC_WorkOrder($job.ID; $workPath)
TEST_Check($checks; "service job exports work order"; $result.ok)
$result:=$maintenance.recordVerified($vehicle.ID; Current date; $vehicle.odometer; $vehicle.engineHours; "service completed")
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Completed")[0]
TEST_Check($checks; "verified service completes plan with evidence link"; $result.ok & ($plan.completionServiceID>0) & ($plan.completionService.reference="service completed") & (ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Planned").length=0) & (ds.Jobs.get($job.ID).state="Closed") & (ds.Vehicles.get($vehicle.ID).status="Available"))
$rows:=PLANNER_Rows().query("vehicleID = :1"; $vehicle.ID)
TEST_Check($checks; "completed plan clears scheduled date"; ($rows.length=1) & ($rows[0].planned="-"))
$other:=ds.Vehicles.query("assetCode = :1"; "WB-102")[0]
$result:=$maintenance.plan($other.ID; Current date+2; "Routine")
TEST_Check($checks; "another vehicle can be planned"; $result.ok)
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $other.ID; "Planned")[0]
$result:=$inventory.reserve($part.ID; $plan.jobID; 1; "cancel-service-reservation")
$reservation:=ds.Reservations.get($result.reservationID)
$result:=$maintenance.cancelPlan($other.ID; "Vehicle retired")
TEST_Check($checks; "reserved parts block plan cancellation"; Not($result.ok))
$result:=$inventory.finishReservation($reservation.ID; "Cancel"; 0)
TEST_Check($checks; "reservation cancellation releases stock with actor"; $result.ok & (ds.Reservations.get($reservation.ID).cancelledBy=Current system user))
$result:=$inventory.finishReservation($reservation.ID; "Cancel"; 0)
TEST_Check($checks; "reservation cancellation retry is idempotent"; $result.ok)
$result:=$maintenance.cancelPlan($other.ID; "")
TEST_Check($checks; "cancellation requires a reason"; Not($result.ok) & (ds.ServicePlans.query("vehicleID = :1 and state = :2"; $other.ID; "Planned").length=1))
$result:=$maintenance.cancelPlan($other.ID; "Vehicle retired")
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $other.ID; "Cancelled")[0]
TEST_Check($checks; "cancellation records reason and actor"; $result.ok & ($plan.cancelReason="Vehicle retired") & ($plan.cancelledBy=Current system user))
TEST_Check($checks; "cancellation closes its unstarted job"; ds.Jobs.get($plan.jobID).state="Cancelled")
$result:=$maintenance.cancelPlan($other.ID; "Again")
TEST_Check($checks; "cancellation cannot overwrite history"; Not($result.ok) & ($plan.cancelReason="Vehicle retired"))
$result:=$maintenance.plan($other.ID; Current date; "Service and repair")
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $other.ID; "Planned")[0]
$result:=$maintenance.startService($other.ID)
$result:=$defects.reportCritical($other.ID; "Critical during service"; $other.odometer)
$repair:=ds.Jobs.query("vehicleID = :1 and requiredSkill = :2 and state = :3"; $other.ID; "Safety"; "Open")[0]
$tasks:=ds.JobTasks.query("jobID = :1"; $repair.ID)
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Repaired")
End for
$result:=$inventory.reserve($part.ID; $repair.ID; 1; "safety-repair-reservation")
$reservation:=ds.Reservations.get($result.reservationID)
$result:=$release.release($repair.ID; "Safety repair complete")
TEST_Check($checks; "reserved parts block safety sign-off"; Not($result.ok) & (ds.Vehicles.get($other.ID).status="Safety hold"))
$result:=$inventory.finishReservation($reservation.ID; "Cancel"; 0)
$result:=$release.release($repair.ID; "Safety repair complete")
TEST_Check($checks; "repair release retains active service hold"; $result.ok & (ds.Vehicles.get($other.ID).status="Workshop"))
$tasks:=ds.JobTasks.query("jobID = :1"; $plan.jobID)
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Serviced")
End for
$result:=$maintenance.recordVerified($other.ID; Current date; $other.odometer; $other.engineHours; "mixed work complete")
TEST_Check($checks; "service completion releases vehicle after repair"; $result.ok & (ds.Vehicles.get($other.ID).status="Available"))
$other:=ds.Vehicles.query("assetCode = :1"; "WB-203")[0]
$result:=$maintenance.plan($other.ID; Current date; "Service before safety repair")
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $other.ID; "Planned")[0]
$result:=$maintenance.startService($other.ID)
$result:=$defects.reportCritical($other.ID; "Outstanding safety repair"; $other.odometer)
$repair:=ds.Jobs.query("vehicleID = :1 and requiredSkill = :2 and state = :3"; $other.ID; "Safety"; "Open")[0]
$tasks:=ds.JobTasks.query("jobID = :1"; $plan.jobID)
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Serviced")
End for
$result:=$maintenance.recordVerified($other.ID; Current date; $other.odometer; $other.engineHours; "service before repair")
TEST_Check($checks; "service completion retains critical safety hold"; $result.ok & (ds.Vehicles.get($other.ID).status="Safety hold"))
$tasks:=ds.JobTasks.query("jobID = :1"; $repair.ID)
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Repaired")
End for
$result:=$release.release($repair.ID; "Safety repair complete")
TEST_Check($checks; "final repair release makes vehicle available"; $result.ok & (ds.Vehicles.get($other.ID).status="Available"))
$other:=ds.Vehicles.query("assetCode = :1"; "WB-204")[0]
$result:=$maintenance.plan($other.ID; Current date+1; "Future service")
$result:=$defects.reportCritical($other.ID; "Repair before service"; $other.odometer)
$repair:=ds.Jobs.query("vehicleID = :1 and requiredSkill = :2 and state = :3"; $other.ID; "Safety"; "Open")[0]
$tasks:=ds.JobTasks.query("jobID = :1"; $repair.ID)
For ($i; 0; $tasks.length-1)
	$result:=$workshop.completeTask($tasks[$i].ID; "Repaired")
End for
$result:=$release.release($repair.ID; "Safety repair complete")
TEST_Check($checks; "unstarted service does not prevent safety release"; $result.ok & (ds.Vehicles.get($other.ID).status="Available"))
$plan:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $other.ID; "Planned")[0]
$result:=$inventory.reserve($part.ID; $plan.jobID; 1; "persist-active-reservation")
TEST_Check($checks; "active reservation saved for restart"; $result.ok)
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "workPath"; $workPath; "timestamp"; Timestamp)
File("/PACKAGE/service-planning-report.json").setText(JSON Stringify($report; *))
QUIT 4D
