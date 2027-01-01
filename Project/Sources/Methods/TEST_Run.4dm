MESSAGES OFF
var $checks : Collection
var $vehicle : cs.VehiclesEntity
var $replacement : cs.VehiclesEntity
var $alternateVehicle : cs.VehiclesEntity
var $driver : cs.DriversEntity
var $alternateDriver : cs.DriversEntity
var $unqualified : cs.DriversEntity
var $defectService : cs.DefectService
var $daily : cs.DailyCheckService
var $assignmentService : cs.AssignmentService
var $interrupted : cs.AssignmentsEntity
var $inventory : cs.InventoryService
var $part : cs.PartsEntity
var $job : cs.JobsEntity
var $search : cs.FleetSearch
var $fleet : cs.FleetService
var $reservation : cs.ReservationsEntity
var $status : Object
var $before : Integer
var $maintenance : cs.MaintenanceService
var $workshop : cs.WorkshopService
var $scheduler : cs.ScheduleService
var $fuel : cs.FuelService
var $meters : cs.MeterService
var $inspections : cs.InspectionService
var $calendar : Collection
var $interruptionRows : Collection
var $meterVehicle : cs.VehiclesEntity
var $task : cs.JobTasksEntity
var $otherJob : cs.JobsEntity
var $booking : cs.BookingsEntity
var $bay1; $bay2 : cs.BaysEntity
var $mechanic1; $mechanic2; $unskilled : cs.MechanicsEntity
var $due : Object
var $result : Object
var $report : Object
var $allPass : Boolean
var $i : Integer
$checks:=New collection()
$defectService:=cs.DefectService.new()
$daily:=cs.DailyCheckService.new()
$assignmentService:=cs.AssignmentService.new()
$inventory:=cs.InventoryService.new()
$search:=cs.FleetSearch.new()
$fleet:=cs.FleetService.new()
$maintenance:=cs.MaintenanceService.new()
$workshop:=cs.WorkshopService.new()
$scheduler:=cs.ScheduleService.new()
$fuel:=cs.FuelService.new()
$meters:=cs.MeterService.new()
$inspections:=cs.InspectionService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
TEST_Check($checks; "32 vehicles"; (ds.Vehicles.all().length=32))
TEST_Check($checks; "seed is idempotent"; SEED_Ensure() & (ds.Vehicles.all().length=32))
TEST_Check($checks; "seed fuel history excludes electric vehicle"; (ds.FuelEvents.all().length=62))
TEST_Check($checks; "seed creates opening meter history"; (ds.MeterEvents.all().length=32))
$result:=$fleet.register("WB-101"; "Duplicate"; "Waste"; "HGV"; "Heavy"; "Diesel"; 0; 0)
TEST_Check($checks; "duplicate asset code rejected"; Not($result.ok) & (ds.Vehicles.all().length=32))
$result:=$fleet.register("TEST-1"; "New vehicle"; "Parks"; "Car"; "Standard"; "Petrol"; -1; 0)
TEST_Check($checks; "negative registration reading rejected"; Not($result.ok) & (ds.Vehicles.all().length=32))
$result:=$fleet.register("test-1"; "New vehicle"; "Parks"; "Car"; "Standard"; "Petrol"; 100; 10)
TEST_Check($checks; "vehicle registered with unique asset code"; $result.ok & (ds.Vehicles.query("assetCode = :1"; "TEST-1").length=1))
$replacement:=ds.Vehicles.query("assetCode = :1"; "TEST-1")[0]
TEST_Check($checks; "registration records opening meters"; (ds.MeterEvents.query("vehicleID = :1 and source = :2"; $replacement.ID; "Registration").length=1))
$due:=$maintenance.due($replacement.ID; Current date)
TEST_Check($checks; "new vehicle service status is unknown"; Not($due.ok))
$status:=ds.MeterEvents.query("vehicleID = :1"; $replacement.ID)[0].drop()
TEST_Check($checks; "registration test meter removed"; $status.success)
$status:=$replacement.drop()
TEST_Check($checks; "registration test data removed"; $status.success & (ds.Vehicles.all().length=32))
TEST_Check($checks; "search uses persisted department"; ($search.search("Waste").length=8))
TEST_Check($checks; "search supports partial asset code"; ($search.search("WB-10").length=2))
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$replacement:=ds.Vehicles.query("assetCode = :1"; "WB-102")[0]
$result:=$fleet.recordProfile($replacement.ID; "Westborough"; "Refuse vehicle"; Current date+30; "")
TEST_Check($checks; "warranty requires reference"; Not($result.ok) & (ds.VehicleProfiles.query("vehicleID = :1"; $replacement.ID).length=1))
$result:=$fleet.recordProfile($replacement.ID; "Westborough"; "Refuse vehicle, revised specification"; Current date+30; "Warranty-123")
TEST_Check($checks; "vehicle details retain historical versions"; $result.ok & (ds.VehicleProfiles.query("vehicleID = :1"; $replacement.ID).length=2))
$due:=$maintenance.due($vehicle.ID; Current date)
TEST_Check($checks; "service not yet due for first vehicle"; $due.ok & Not($due.due))
$due:=$maintenance.due($replacement.ID; Current date)
TEST_Check($checks; "service due by elapsed time"; $due.ok & $due.dueByDate)
$result:=$maintenance.setIntervals($replacement.ID; 0; 10000; 500; "Invalid")
TEST_Check($checks; "invalid service interval rejected"; Not($result.ok) & (ds.IntervalEvents.all().length=0))
$result:=$maintenance.setIntervals($replacement.ID; 120; 8000; 400; "Usage changed")
TEST_Check($checks; "service interval change recorded"; $result.ok & (ds.IntervalEvents.all().length=1) & (ds.Vehicles.get($replacement.ID).serviceDays=120))
$result:=$maintenance.setIntervals($replacement.ID; 120; 8000; 400; "Repeat")
TEST_Check($checks; "unchanged interval creates no duplicate"; $result.ok & (ds.IntervalEvents.all().length=1))
$vehicle.serviceDistance:=5000
$status:=$vehicle.save()
TEST_Check($checks; "service threshold test setup"; $status.success)
$due:=$maintenance.due($vehicle.ID; Current date)
TEST_Check($checks; "service due at distance threshold"; $due.ok & $due.dueByDistance)
$vehicle.serviceDistance:=10000
$status:=$vehicle.save()
TEST_Check($checks; "service threshold test restored"; $status.success)
$vehicle.engineHours:=$vehicle.engineHours+100
$status:=$vehicle.save()
$due:=$maintenance.due($vehicle.ID; Current date)
TEST_Check($checks; "service due at engine-hour threshold"; $status.success & $due.ok & $due.dueByHours)
$vehicle.engineHours:=$vehicle.engineHours-100
$status:=$vehicle.save()
TEST_Check($checks; "engine-hour threshold test restored"; $status.success)
$result:=$maintenance.recordVerified($vehicle.ID; Current date; $vehicle.odometer+1; $vehicle.engineHours; "test-service")
TEST_Check($checks; "service cannot exceed current meter"; Not($result.ok))
$result:=$maintenance.recordVerified($vehicle.ID; Current date-1; $vehicle.odometer-500; $vehicle.engineHours-10; "test-service")
TEST_Check($checks; "supervisor records verified service"; $result.ok)
$due:=$maintenance.due($vehicle.ID; Current date)
TEST_Check($checks; "planner uses latest verified service"; $due.ok & ($due.nextDistance=($vehicle.odometer-500+$vehicle.serviceDistance)))
$result:=$maintenance.recordVerified($vehicle.ID; Current date-1; $vehicle.odometer-500; $vehicle.engineHours-10; "test-service")
TEST_Check($checks; "duplicate service date rejected"; Not($result.ok))
$driver:=ds.Drivers.query("fullName = :1"; "Alex Morgan")[0]
$unqualified:=ds.Drivers.query("fullName = :1"; "Sam Taylor")[0]
$result:=$assignmentService.assign($vehicle.ID; $driver.ID; "North collection"; ""; "Morning"; 0)
TEST_Check($checks; "assignment requires department"; Not($result.ok) & (ds.Assignments.all().length=0))
$result:=$assignmentService.assign($vehicle.ID; $driver.ID; "North collection"; "Waste"; ""; 0)
TEST_Check($checks; "assignment requires shift"; Not($result.ok) & (ds.Assignments.all().length=0))
$result:=$assignmentService.assign($vehicle.ID; $unqualified.ID; "North collection"; "Waste"; "Morning"; 0)
TEST_Check($checks; "unqualified driver rejected"; Not($result.ok))
TEST_Check($checks; "ineligible assignment writes nothing"; (ds.Assignments.all().length=0))
$result:=$assignmentService.assign($vehicle.ID; $driver.ID; "North collection"; "Waste"; "Morning"; 0)
TEST_Check($checks; "qualified assignment succeeds"; $result.ok)
TEST_Check($checks; "assignment retains department and shift"; ds.Assignments.query("route = :1 and department = :2 and shift = :3"; "North collection"; "Waste"; "Morning").length=1)
$vehicle:=ds.Vehicles.get($vehicle.ID)
$result:=$defectService.reportCritical($vehicle.ID; "Brake pedal travel"; $vehicle.odometer-1)
TEST_Check($checks; "backward reading rejected"; Not($result.ok))
TEST_Check($checks; "rejection writes no defect or job"; (ds.Defects.all().length=0) & (ds.Jobs.all().length=0))
$result:=$daily.record($vehicle.ID; $driver.ID; "Critical"; "Brake pedal travel"; "PHOTO-BRAKE"; $vehicle.odometer+10; $vehicle.engineHours)
TEST_Check($checks; "critical morning check succeeds"; $result.ok & (ds.DailyChecks.query("vehicleID = :1 and driverID = :2 and attachmentRef = :3"; $vehicle.ID; $driver.ID; "PHOTO-BRAKE").length=1))
$vehicle:=ds.Vehicles.get($vehicle.ID)
TEST_Check($checks; "vehicle on safety hold"; ($vehicle.status="Safety hold"))
TEST_Check($checks; "defect and job created"; (ds.Defects.all().length=1) & (ds.Jobs.all().length=1))
TEST_Check($checks; "job points to the reported defect"; (ds.Jobs.all()[0].defectID=ds.Defects.all()[0].ID))
$job:=ds.Jobs.all()[0]
$bay1:=ds.Bays.query("name = :1"; "Bay 1")[0]
$bay2:=ds.Bays.query("name = :1"; "Bay 2")[0]
$mechanic1:=ds.Mechanics.query("name = :1"; "Charlie James")[0]
$mechanic2:=ds.Mechanics.query("name = :1"; "Drew Wilson")[0]
$unskilled:=ds.Mechanics.query("name = :1"; "Sidney Khan")[0]
$result:=$scheduler.book($job.ID; $bay1.ID; $unskilled.ID; Current date)
TEST_Check($checks; "mechanic without safety skill rejected"; Not($result.ok) & (ds.Bookings.all().length=0))
$result:=$scheduler.book($job.ID; $bay1.ID; $mechanic1.ID; Current date-1)
TEST_Check($checks; "past booking rejected"; Not($result.ok) & (ds.Bookings.all().length=0))
$result:=$scheduler.book($job.ID; $bay1.ID; $mechanic1.ID; Current date)
TEST_Check($checks; "qualified workshop capacity booked"; $result.ok)
$result:=$scheduler.book($job.ID; $bay1.ID; $mechanic1.ID; Current date)
TEST_Check($checks; "booking retry is idempotent"; $result.ok & (ds.Bookings.all().length=1))
$otherJob:=ds.Jobs.new()
$otherJob.vehicleID:=$vehicle.ID
$otherJob.defectID:=$job.defectID
$otherJob.state:="Open"
$otherJob.openedOn:=Current date
$otherJob.requiredSkill:="Safety"
$status:=$otherJob.save()
TEST_Check($checks; "capacity conflict test setup"; $status.success)
$result:=$scheduler.book($otherJob.ID; $bay1.ID; $mechanic2.ID; Current date)
TEST_Check($checks; "double-booked bay rejected"; Not($result.ok) & (ds.Bookings.all().length=1))
$result:=$scheduler.book($otherJob.ID; $bay2.ID; $mechanic1.ID; Current date)
TEST_Check($checks; "double-booked mechanic rejected"; Not($result.ok) & (ds.Bookings.all().length=1))
$status:=$otherJob.drop()
TEST_Check($checks; "capacity conflict test cleaned up"; $status.success)
TEST_Check($checks; "required workshop tasks created"; (ds.JobTasks.query("state = :1"; "Pending").length=3))
$task:=ds.JobTasks.all().orderBy("ID")[0]
$result:=$workshop.completeTask($task.ID; "")
TEST_Check($checks; "empty task outcome rejected"; Not($result.ok))
$result:=$workshop.completeTask($task.ID; "Pads replaced")
TEST_Check($checks; "task outcome recorded"; $result.ok)
$result:=$workshop.completeTask($task.ID; "Duplicate")
TEST_Check($checks; "completed task cannot be overwritten"; Not($result.ok))
TEST_Check($checks; "remaining tasks do not release vehicle"; (ds.JobTasks.query("state = :1"; "Pending").length=2) & (ds.Vehicles.get($vehicle.ID).status="Safety hold"))
$result:=$fuel.summary($vehicle.ID)
TEST_Check($checks; "fuel cost per distance uses persisted history"; $result.ok & ($result.distanceKm=500) & ($result.costPence=35000) & ($result.pencePerKm=70))
$result:=$fuel.record($vehicle.ID; $vehicle.odometer-1; 10000; 12000; "test-fuel")
TEST_Check($checks; "fuel reading cannot go backwards"; Not($result.ok) & (ds.FuelEvents.all().length=62))
$result:=$fuel.record($vehicle.ID; $vehicle.odometer+100; 10000; 12000; "test-fuel")
TEST_Check($checks; "fuel transaction recorded"; $result.ok & (ds.FuelEvents.all().length=63))
$result:=$fuel.record($vehicle.ID; $vehicle.odometer+100; 10000; 12000; "test-fuel")
TEST_Check($checks; "fuel retry is idempotent"; $result.ok & (ds.FuelEvents.all().length=63))
$result:=$fuel.record($vehicle.ID; $vehicle.odometer+100; 10000; 12001; "test-fuel")
TEST_Check($checks; "fuel operation ID cannot change amount"; Not($result.ok))
$result:=$fuel.summary($vehicle.ID)
TEST_Check($checks; "fuel summary reflects new transaction"; $result.ok & ($result.distanceKm=1110) & ($result.costPence=47000))
$result:=$fuel.record(ds.Vehicles.query("assetCode = :1"; "WB-408")[0].ID; 100000; 1000; 1000; "test-electric")
TEST_Check($checks; "fuel is rejected for electric vehicle"; Not($result.ok))
$meterVehicle:=ds.Vehicles.query("assetCode = :1"; "WB-408")[0]
$result:=$meters.record($meterVehicle.ID; $meterVehicle.odometer-1; $meterVehicle.engineHours; "Counter check")
TEST_Check($checks; "manual meters reject backwards odometer"; Not($result.ok))
$result:=$meters.record($meterVehicle.ID; $meterVehicle.odometer; $meterVehicle.engineHours-1; "Counter check")
TEST_Check($checks; "manual meters reject backwards hours"; Not($result.ok))
$result:=$meters.record($meterVehicle.ID; $meterVehicle.odometer; $meterVehicle.engineHours+5; "Counter check")
TEST_Check($checks; "manual hours and history persist"; $result.ok & (ds.Vehicles.get($meterVehicle.ID).engineHours=($meterVehicle.engineHours+5)) & (ds.MeterEvents.query("vehicleID = :1 and source = :2"; $meterVehicle.ID; "Manual").length=1))
$result:=$meters.record($meterVehicle.ID; $meterVehicle.odometer; $meterVehicle.engineHours+5; "Counter check")
TEST_Check($checks; "manual duplicate rejected"; Not($result.ok) & (ds.MeterEvents.query("vehicleID = :1 and source = :2"; $meterVehicle.ID; "Manual").length=1))
TEST_Check($checks; "fuel and defect readings have history"; (ds.MeterEvents.query("source = :1"; "Fuel").length=1) & (ds.MeterEvents.query("source = :1"; "Defect").length=1))
$result:=$inspections.record($meterVehicle.ID; "Annual"; Current date-1; Current date+30; "Pass"; "")
TEST_Check($checks; "inspection requires evidence"; Not($result.ok) & (ds.Inspections.all().length=0))
$result:=$inspections.record($meterVehicle.ID; "Annual"; Current date-1; Current date+30; "Pass"; "CERT-1")
TEST_Check($checks; "inspection records evidence"; $result.ok & (ds.Inspections.all().length=1))
$calendar:=$inspections.calendar()
TEST_Check($checks; "calendar flags upcoming inspection"; ($calendar.length=1) & ($calendar[0].state="Due soon"))
$result:=$inspections.record($meterVehicle.ID; "Annual"; Current date-2; Current date+90; "Pass"; "CERT-2")
$calendar:=$inspections.calendar()
TEST_Check($checks; "calendar shows latest inspection without erasing history"; $result.ok & ($calendar.length=1) & ($calendar[0].state="Due soon") & (ds.Inspections.all().length=2))
$vehicle:=ds.Vehicles.get($vehicle.ID)
$part:=ds.Parts.query("partCode = :1"; "BR-100")[0]
$job:=ds.Jobs.all()[0]
TEST_Check($checks; "opening stock from ledger"; ($inventory.available($part.ID)=12))
$result:=$inventory.issue($part.ID; $job.ID; 2; 0; "test-no-cost")
TEST_Check($checks; "part issue requires unit cost"; Not($result.ok) & (ds.Reservations.all().length=0))
$result:=$inventory.issue($part.ID; $job.ID; 13; 250; "test-overissue")
TEST_Check($checks; "overissue rejected"; Not($result.ok))
TEST_Check($checks; "overissue creates no reservation or movement"; (ds.Reservations.all().length=0) & (ds.StockMovements.all().length=5))
$result:=$inventory.issue($part.ID; $job.ID; 2; 250; "test-issue")
TEST_Check($checks; "part issue succeeds"; $result.ok)
TEST_Check($checks; "issue reduces stock in ledger"; ($inventory.available($part.ID)=10))
TEST_Check($checks; "issue snapshots unit and extended cost"; ds.PartIssueCosts.query("unitPence = :1 and amountPence = :2"; 250; 500).length=1)
$result:=$inventory.issue($part.ID; $job.ID; 2; 250; "test-issue")
TEST_Check($checks; "issue retry is idempotent"; $result.ok & (ds.StockMovements.all().length=6))
$result:=$inventory.issue($part.ID; $job.ID; 3; 250; "test-issue")
TEST_Check($checks; "operation ID cannot be reused for a different quantity"; Not($result.ok) & ($inventory.available($part.ID)=10))
$result:=$inventory.issue($part.ID; $job.ID; 2; 251; "test-issue")
TEST_Check($checks; "operation ID cannot be reused for a different unit cost"; Not($result.ok) & ($inventory.available($part.ID)=10))
$before:=ds.Reservations.all().length
Try
	ds.startTransaction()
	$reservation:=ds.Reservations.new()
	$reservation.partID:=$part.ID
	$reservation.jobID:=$job.ID
	$reservation.quantity:=1
	$reservation.state:="Reserved"
	$reservation.operationID:="rollback-probe"
	$status:=$reservation.save()
	If (Not($status.success))
		throw(1001; "Rollback probe save failed.")
	End if
	throw(1002; "Force transaction rollback.")
Catch
	ds.cancelTransaction()
End try
TEST_Check($checks; "transaction rollback removes a saved reservation"; (ds.Reservations.all().length=$before) & ($inventory.available($part.ID)=10))
TEST_Check($checks; "active route interrupted"; (ds.Assignments.all()[0].state="Interrupted"))
$result:=$assignmentService.assign($vehicle.ID; $driver.ID; "North collection"; "Waste"; "Morning"; 0)
TEST_Check($checks; "held vehicle cannot be assigned"; Not($result.ok))
$interrupted:=ds.Assignments.query("route = :1 and state = :2"; "North collection"; "Interrupted")[0]
$interruptionRows:=INTERRUPT_Rows()
TEST_Check($checks; "interrupted route is visible as needing cover"; ($interruptionRows.length=1) & ($interruptionRows[0].coverage="Needs cover"))
$result:=$assignmentService.assign($replacement.ID; $driver.ID; "Other route"; "Waste"; "Morning"; $interrupted.ID)
TEST_Check($checks; "cover must match interrupted task"; Not($result.ok) & (ds.Assignments.all().length=1))
$result:=$assignmentService.assign($replacement.ID; $driver.ID; "North collection"; "Waste"; "Morning"; $interrupted.ID)
TEST_Check($checks; "qualified replacement can be assigned"; $result.ok)
TEST_Check($checks; "replacement links to interrupted route"; ds.Assignments.query("replacesID = :1 and state = :2"; $interrupted.ID; "Active").length=1)
$interruptionRows:=INTERRUPT_Rows()
TEST_Check($checks; "interrupted route shows linked cover"; ($interruptionRows.length=1) & ($interruptionRows[0].coverage="Covered"))
$alternateVehicle:=ds.Vehicles.query("assetCode = :1"; "WB-501")[0]
$alternateDriver:=ds.Drivers.query("fullName = :1"; "Priya Shah")[0]
$result:=$assignmentService.assign($alternateVehicle.ID; $alternateDriver.ID; "North collection"; "Waste"; "Morning"; $interrupted.ID)
TEST_Check($checks; "interrupted route cannot be covered twice"; Not($result.ok) & (Position("already has cover"; $result.message)>0) & (ds.Assignments.all().length=2))
$result:=$defectService.reportCritical($vehicle.ID; "Brake pedal travel"; $vehicle.odometer)
TEST_Check($checks; "repeat report rejected"; Not($result.ok))
TEST_Check($checks; "repeat does not duplicate records"; (ds.Defects.all().length=1) & (ds.Jobs.all().length=1))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/test-report.json").setText(JSON Stringify($report; *))
QUIT 4D
