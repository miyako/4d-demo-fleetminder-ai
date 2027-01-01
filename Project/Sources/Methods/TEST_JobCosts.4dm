MESSAGES OFF
var $checks : Collection
var $defects : cs.DefectService
var $costs : cs.JobCostService
var $vehicle : cs.VehiclesEntity
var $job : cs.JobsEntity
var $result; $status; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$defects:=cs.DefectService.new()
$costs:=cs.JobCostService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$result:=$defects.reportCritical($vehicle.ID; "Cost test"; $vehicle.odometer)
TEST_Check($checks; "test job created"; $result.ok)
$job:=ds.Jobs.query("vehicleID = :1"; $vehicle.ID)[0]
$result:=$costs.record($job.ID; "Labour"; "Brake repair"; 90; 5500; 0; "cost-labour")
TEST_Check($checks; "labour cost calculated in pence"; $result.ok & (ds.JobCosts.query("operationID = :1"; "cost-labour")[0].amountPence=8250))
$result:=$costs.record($job.ID; "Labour"; "Brake repair"; 90; 5500; 0; "cost-labour")
TEST_Check($checks; "labour retry is idempotent"; $result.ok & (ds.JobCosts.all().length=1))
$result:=$costs.record($job.ID; "Labour"; "Brake repair"; 91; 5500; 0; "cost-labour")
TEST_Check($checks; "operation ID cannot change labour"; Not($result.ok) & (ds.JobCosts.all().length=1))
$result:=$costs.record($job.ID; "Subcontract"; "Specialist test"; 0; 0; 12000; "cost-subcontract")
TEST_Check($checks; "subcontract amount recorded"; $result.ok & (ds.JobCosts.all().sum("amountPence")=20250))
TEST_Check($checks; "vehicle work cost totals both categories"; ($costs.totalForVehicle($vehicle.ID)=20250))
$result:=$costs.record($job.ID; "Subcontract"; "Invalid"; 1; 0; 1; "cost-invalid")
TEST_Check($checks; "invalid mixed cost rejected"; Not($result.ok) & (ds.JobCosts.all().length=2))
$job.state:="Closed"
$status:=$job.save()
$result:=$costs.record($job.ID; "Subcontract"; "Late"; 0; 0; 100; "cost-late")
TEST_Check($checks; "closed job rejects new cost"; $status.success & Not($result.ok))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/job-cost-report.json").setText(JSON Stringify($report; *))
QUIT 4D
