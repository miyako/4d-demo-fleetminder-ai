#DECLARE($jobID : Integer; $path : Text) -> $result : Object
var $job : cs.JobsEntity
var $data : Object
var $costs : cs.CostService
var $summary : Object
var $costLine : Text
$result:=New object("ok"; False; "message"; "Work order was not exported.")
$job:=ds.Jobs.get($jobID)
If ($job=Null)
	$result.message:="The workshop job does not exist."
	return $result
End if
$costs:=cs.CostService.new()
$summary:=$costs.jobSummary($job.ID)
$costLine:=$summary.message
If ($summary.ok)
	$costLine:="Work "+String($summary.workPence)+"p  /  parts "+String($summary.partsPence)+"p  /  total "+String($summary.totalPence)+"p"
End if
$data:=New object("number"; "WO-"+String($job.ID); "asset"; $job.vehicle.assetCode; "vehicle"; $job.vehicle.description; "department"; $job.vehicle.department; "state"; $job.state; "opened"; String($job.openedOn; "yyyy-MM-dd"); "defect"; $job.defect.description; "reading"; String($job.defect.reading); "costLine"; $costLine)
$result:=DOC_Render("WorkOrder"; $data; $path)
