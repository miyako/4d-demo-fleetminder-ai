MESSAGES OFF
var $checks : Collection
var $energy : cs.EnergyService
var $meters : cs.MeterService
var $vehicle; $diesel : cs.VehiclesEntity
var $reading; $hours; $i : Integer
var $result; $report : Object
var $allPass : Boolean
$checks:=New collection()
$energy:=cs.EnergyService.new()
$meters:=cs.MeterService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-408")[0]
$diesel:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$reading:=$vehicle.odometer
$hours:=$vehicle.engineHours
$result:=$energy.record($diesel.ID; $diesel.odometer; 1000; 500; "wrong-energy")
TEST_Check($checks; "charging rejected for diesel"; Not($result.ok) & (ds.EnergyEvents.all().length=0))
$result:=$energy.record($vehicle.ID; $reading-1; 1000; 500; "energy-1")
TEST_Check($checks; "backward charging reading rejected"; Not($result.ok))
$result:=$energy.record($vehicle.ID; $reading+10; 1000; 500; "energy-1")
TEST_Check($checks; "charging transaction recorded"; $result.ok & (ds.EnergyEvents.all().length=1) & (ds.Vehicles.get($vehicle.ID).odometer=($reading+10)))
$result:=$energy.record($vehicle.ID; $reading+10; 1000; 500; "energy-1")
TEST_Check($checks; "charging retry is idempotent"; $result.ok & (ds.EnergyEvents.all().length=1))
$result:=$energy.record($vehicle.ID; $reading+10; 1000; 501; "energy-1")
TEST_Check($checks; "operation ID cannot change amount"; Not($result.ok))
$result:=$energy.record($vehicle.ID; $reading+110; 2000; 1000; "energy-2")
TEST_Check($checks; "second charging transaction recorded"; $result.ok & (ds.EnergyEvents.all().length=2))
$result:=$energy.summary($vehicle.ID)
TEST_Check($checks; "charging cost per distance calculated"; $result.ok & ($result.distanceKm=100) & ($result.costPence=1000) & ($result.pencePerKm=10))
$result:=$meters.correct($vehicle.ID; $reading+109; $hours; "Odometer correction")
TEST_Check($checks; "meter correction recorded"; $result.ok)
$result:=$energy.summary($vehicle.ID)
TEST_Check($checks; "meter correction suppresses misleading cost per distance"; Not($result.ok))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/energy-report.json").setText(JSON Stringify($report; *))
QUIT 4D
