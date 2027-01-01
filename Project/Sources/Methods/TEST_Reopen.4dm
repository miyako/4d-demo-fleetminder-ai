MESSAGES OFF
var $vehicle : cs.VehiclesEntity
var $checks : Collection
var $report : Object
var $inventory : cs.InventoryService
var $part : cs.PartsEntity
var $inspections : cs.InspectionService
var $calendar : Collection
$checks:=New collection()
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
TEST_Check($checks; "safety hold persisted"; ($vehicle.status="Safety hold"))
TEST_Check($checks; "defect persisted"; (ds.Defects.all().length=1))
TEST_Check($checks; "critical morning check and both meters persisted"; ds.DailyChecks.query("vehicleID = :1 and outcome = :2 and attachmentRef = :3 and engineHours = :4"; $vehicle.ID; "Critical"; "PHOTO-BRAKE"; $vehicle.engineHours).length=1)
TEST_Check($checks; "job persisted"; (ds.Jobs.all().length=1))
TEST_Check($checks; "interrupted and replacement assignments persisted"; (ds.Assignments.all().length=2))
TEST_Check($checks; "part issue cost snapshot persisted"; ds.PartIssueCosts.query("unitPence = :1 and amountPence = :2"; 250; 500).length=1)
TEST_Check($checks; "assignment department and shift persist"; ds.Assignments.query("department = :1 and shift = :2"; "Waste"; "Morning").length=2)
TEST_Check($checks; "replacement link persists"; ds.Assignments.query("replacesID > :1"; 0).length=1)
TEST_Check($checks; "workshop task outcome persisted"; (ds.JobTasks.query("state = :1 and outcome = :2"; "Completed"; "Pads replaced").length=1))
TEST_Check($checks; "workshop capacity booking persisted"; (ds.Bookings.query("state = :1"; "Booked").length=1))
TEST_Check($checks; "fuel transaction and odometer persisted"; (ds.FuelEvents.query("operationID = :1"; "test-fuel").length=1) & ($vehicle.odometer=25110))
TEST_Check($checks; "verified service persisted"; (ds.ServiceRecords.query("vehicleID = :1 and reference = :2"; $vehicle.ID; "test-service").length=1))
TEST_Check($checks; "meter history persisted"; (ds.MeterEvents.query("source = :1"; "Manual").length=1))
TEST_Check($checks; "vehicle profile versions persisted"; (ds.VehicleProfiles.query("vehicleID = :1"; ds.Vehicles.query("assetCode = :1"; "WB-102")[0].ID).length=2))
TEST_Check($checks; "service interval history persisted"; (ds.IntervalEvents.all().length=1) & (ds.Vehicles.query("assetCode = :1"; "WB-102")[0].serviceDays=120))
$inspections:=cs.InspectionService.new()
$calendar:=$inspections.calendar()
TEST_Check($checks; "inspection history and latest result persisted"; (ds.Inspections.all().length=2) & ($calendar.length=1) & ($calendar[0].state="Due soon"))
$inventory:=cs.InventoryService.new()
$part:=ds.Parts.query("partCode = :1"; "BR-100")[0]
TEST_Check($checks; "stock ledger persisted"; ($inventory.available($part.ID)=10))
$report:=New object("checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/reopen-report.json").setText(JSON Stringify($report; *))
QUIT 4D
