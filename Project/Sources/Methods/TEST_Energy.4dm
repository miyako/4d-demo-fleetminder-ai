MESSAGES OFF
var $checks : Collection
var $energy : cs.EnergyService
var $meters : cs.MeterService
var $fuel : cs.FuelService
var $vehicle; $diesel : cs.VehiclesEntity
var $event : cs.EnergyEventsEntity
var $reading; $hours; $i : Integer
var $result; $report : Object
var $allPass : Boolean
$checks:=New collection()
$energy:=cs.EnergyService.new()
$meters:=cs.MeterService.new()
$fuel:=cs.FuelService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-408")[0]
$diesel:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$reading:=$vehicle.odometer
$hours:=$vehicle.engineHours
$result:=$fuel.hourSummary($diesel.ID)
TEST_Check($checks; "fuel cost per operating hour uses seeded history"; $result.ok & ($result.operatingHours=40) & ($result.costPence=35000) & ($result.pencePerHour=875))
$result:=$energy.record($diesel.ID; $diesel.odometer; 1000; 500; "wrong-energy")
TEST_Check($checks; "charging rejected for diesel"; Not($result.ok) & (ds.EnergyEvents.all().length=0))
$result:=$energy.record($vehicle.ID; $reading-1; 1000; 500; "energy-1")
TEST_Check($checks; "backward charging reading rejected"; Not($result.ok))
$result:=$energy.record($vehicle.ID; $reading+10; 1000; 500; "energy-1")
TEST_Check($checks; "charging transaction recorded"; $result.ok & (ds.EnergyEvents.all().length=1) & (ds.Vehicles.get($vehicle.ID).odometer=($reading+10)))
$result:=$energy.hourSummary($vehicle.ID)
TEST_Check($checks; "one purchase cannot establish an hourly rate"; Not($result.ok))
$result:=$energy.record($vehicle.ID; $reading+10; 1000; 500; "energy-1")
TEST_Check($checks; "charging retry is idempotent"; $result.ok & (ds.EnergyEvents.all().length=1))
$result:=$energy.record($vehicle.ID; $reading+10; 1000; 501; "energy-1")
TEST_Check($checks; "operation ID cannot change amount"; Not($result.ok))
$result:=$meters.record($vehicle.ID; $reading+10; $hours+5; "Hour meter before charge")
TEST_Check($checks; "operating hours updated before next purchase"; $result.ok)
$result:=$energy.record($vehicle.ID; $reading+110; 2000; 1000; "energy-2")
TEST_Check($checks; "second charging transaction recorded"; $result.ok & (ds.EnergyEvents.all().length=2))
$result:=$energy.summary($vehicle.ID)
TEST_Check($checks; "charging cost per distance calculated"; $result.ok & ($result.distanceKm=100) & ($result.costPence=1000) & ($result.pencePerKm=10))
$result:=$energy.hourSummary($vehicle.ID)
TEST_Check($checks; "charging cost per operating hour calculated"; $result.ok & ($result.operatingHours=5) & ($result.costPence=1000) & ($result.pencePerHour=200))
$event:=ds.EnergyEvents.query("operationID = :1"; "energy-1")[0]
$event.hoursKnown:=False
$result:=$event.save()
$result:=$energy.hourSummary($vehicle.ID)
TEST_Check($checks; "missing hour snapshot suppresses rate"; Not($result.ok))
$event.hoursKnown:=True
$result:=$event.save()
$event:=ds.EnergyEvents.query("operationID = :1"; "energy-2")[0]
$event.engineHours:=$hours-1
$result:=$event.save()
$result:=$energy.hourSummary($vehicle.ID)
TEST_Check($checks; "decreasing operating hours suppress rate"; Not($result.ok))
$event.engineHours:=$hours
$result:=$event.save()
$result:=$energy.hourSummary($vehicle.ID)
TEST_Check($checks; "unchanged operating hours suppress rate"; Not($result.ok))
$event.engineHours:=$hours+5
$result:=$event.save()
$result:=$meters.correct($vehicle.ID; $reading+109; $hours+5; "Odometer correction")
TEST_Check($checks; "meter correction recorded"; $result.ok)
$result:=$energy.summary($vehicle.ID)
TEST_Check($checks; "meter correction suppresses misleading cost per distance"; Not($result.ok))
$result:=$energy.hourSummary($vehicle.ID)
TEST_Check($checks; "meter correction suppresses misleading cost per hour"; Not($result.ok))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/energy-report.json").setText(JSON Stringify($report; *))
QUIT 4D
