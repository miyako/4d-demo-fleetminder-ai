MESSAGES OFF
var $checks : Collection
var $vehicle : cs.VehiclesEntity
var $report : Object
$checks:=New collection()
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
TEST_Check($checks; "released vehicle assignment persisted"; ($vehicle.status="Assigned") & (ds.Assignments.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Active").length=1))
TEST_Check($checks; "job closure persisted"; (ds.Jobs.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Closed").length=1))
TEST_Check($checks; "defect resolution persisted"; (ds.Defects.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Resolved").length=1))
TEST_Check($checks; "authorised sign-off persisted"; (ds.ReleaseEvents.query("authorizer = :1 and note = :2"; Current system user; "All checks passed").length=1))
TEST_Check($checks; "closed booking persisted"; (ds.Bookings.query("state = :1"; "Closed").length=1))
TEST_Check($checks; "route completion persisted"; (ds.Assignments.query("route = :1 and state = :2"; "North collection"; "Completed").length=1))
$report:=New object("checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/reopen-release-report.json").setText(JSON Stringify($report; *))
QUIT 4D
