MESSAGES OFF
var $checks : Collection
var $energy : cs.EnergyService
var $fuel : cs.FuelService
var $vehicle; $diesel : cs.VehiclesEntity
var $events : cs.EnergyEventsSelection
var $result; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$energy:=cs.EnergyService.new()
$fuel:=cs.FuelService.new()
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-408")[0]
$diesel:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$events:=ds.EnergyEvents.query("vehicleID = :1"; $vehicle.ID).orderBy("ID")
TEST_Check($checks; "charging hour snapshots survive restart"; ($events.length=2) & $events[0].hoursKnown & $events[1].hoursKnown & (($events[1].engineHours-$events[0].engineHours)=5))
$result:=$energy.hourSummary($vehicle.ID)
TEST_Check($checks; "correction still blocks hourly rate after restart"; Not($result.ok))
$result:=$fuel.hourSummary($diesel.ID)
TEST_Check($checks; "fuel hourly rate survives restart"; $result.ok & ($result.operatingHours=40) & ($result.pencePerHour=875))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/energy-reopen-report.json").setText(JSON Stringify($report; *))
QUIT 4D
