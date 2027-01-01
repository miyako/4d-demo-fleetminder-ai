MESSAGES OFF
var $checks : Collection
var $job : cs.JobsEntity
var $estimates : cs.JobEstimatesSelection
var $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$job:=ds.Jobs.query("vehicleID = :1"; ds.Vehicles.query("assetCode = :1"; "WB-101")[0].ID)[0]
$estimates:=ds.JobEstimates.query("jobID = :1"; $job.ID).orderBy("ID")
TEST_Check($checks; "estimate history persists across restart"; ($estimates.length=2) & ($estimates[0].reason="Parts expected") & ($estimates[1].reason="Specialist availability"))
TEST_Check($checks; "latest estimate retains its date and actor"; ($estimates[1].completionOn=($estimates[1].recordedOn+3)) & ($estimates[1].recordedBy=Current system user))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/schedule-reopen-report.json").setText(JSON Stringify($report; *))
QUIT 4D
