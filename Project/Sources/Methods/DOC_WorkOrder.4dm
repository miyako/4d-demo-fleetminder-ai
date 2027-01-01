#DECLARE($jobID : Integer; $path : Text) -> $result : Object
var $job : cs.JobsEntity
var $data : Object
var $costs : cs.CostService
var $summary : Object
var $costLine : Text
var $workDescription; $reading : Text
var $lines; $block : Collection
var $tasks : cs.JobTasksSelection
var $reservations : cs.ReservationsSelection
var $workCosts : cs.JobCostsSelection
var $releases : cs.ReleaseEventsSelection
var $issueCosts : cs.PartIssueCostsSelection
var $i : Integer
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
$workDescription:="Preventive service"
$reading:=String($job.vehicle.odometer)
If ($job.defect#Null)
	$workDescription:=$job.defect.description
	$reading:=String($job.defect.reading)
End if
$data:=New object("number"; "WO-"+String($job.ID); "asset"; $job.vehicle.assetCode; "vehicle"; $job.vehicle.description; "department"; $job.vehicle.department; "state"; $job.state; "opened"; String($job.openedOn; "yyyy-MM-dd"); "defect"; "See work order details on following pages."; "reading"; $reading; "costLine"; $costLine)
$lines:=New collection()
DOC_AddLines($lines; "WORK DESCRIPTION")
DOC_AddLines($lines; $workDescription)
DOC_AddLines($lines; "")
DOC_AddLines($lines; "MANDATORY TASKS")
$tasks:=ds.JobTasks.query("jobID = :1"; $job.ID).orderBy("ID asc")
If ($tasks.length=0)
	DOC_AddLines($lines; "No tasks recorded.")
End if
For ($i; 0; $tasks.length-1)
	$block:=New collection()
	DOC_AddLines($block; "Task "+String($tasks[$i].ID)+" / "+$tasks[$i].state)
	DOC_AddLines($block; $tasks[$i].description)
	If (Length($tasks[$i].outcome)>0)
		DOC_AddLines($block; "Outcome: "+$tasks[$i].outcome)
	End if
	If (Length($tasks[$i].completedBy)>0)
		DOC_AddLines($block; "Completed by "+$tasks[$i].completedBy+" on "+String($tasks[$i].completedOn; "yyyy-MM-dd"))
	End if
	DOC_AddLines($block; "")
	DOC_AddBlock($lines; $block)
End for
DOC_AddLines($lines; "PARTS / RESERVATIONS")
$reservations:=ds.Reservations.query("jobID = :1"; $job.ID).orderBy("ID asc")
If ($reservations.length=0)
	DOC_AddLines($lines; "No parts recorded.")
End if
For ($i; 0; $reservations.length-1)
	$block:=New collection()
	DOC_AddLines($block; $reservations[$i].part.partCode+" / "+$reservations[$i].part.description)
	DOC_AddLines($block; "Quantity "+String($reservations[$i].quantity)+" / "+$reservations[$i].state)
	$issueCosts:=ds.PartIssueCosts.query("reservationID = :1"; $reservations[$i].ID)
	If ($issueCosts.length=1)
		DOC_AddLines($block; "Unit "+String($issueCosts[0].unitPence)+"p / issued total "+String($issueCosts[0].amountPence)+"p")
	Else
		If ($reservations[$i].state="Consumed")
			DOC_AddLines($block; "WARNING: issued part cost missing.")
		End if
	End if
	DOC_AddLines($block; "")
	DOC_AddBlock($lines; $block)
End for
DOC_AddLines($lines; "LABOUR AND SUBCONTRACT COSTS")
$workCosts:=ds.JobCosts.query("jobID = :1"; $job.ID).orderBy("ID asc")
If ($workCosts.length=0)
	DOC_AddLines($lines; "No work costs recorded.")
End if
For ($i; 0; $workCosts.length-1)
	$block:=New collection()
	DOC_AddLines($block; $workCosts[$i].category+" / "+$workCosts[$i].description)
	DOC_AddLines($block; String($workCosts[$i].minutes)+" minutes / rate "+String($workCosts[$i].ratePence)+"p / amount "+String($workCosts[$i].amountPence)+"p")
	DOC_AddLines($block; "Recorded by "+$workCosts[$i].recordedBy+" on "+String($workCosts[$i].recordedOn; "yyyy-MM-dd"))
	DOC_AddLines($block; "")
	DOC_AddBlock($lines; $block)
End for
DOC_AddLines($lines; "RELEASE")
$releases:=ds.ReleaseEvents.query("jobID = :1"; $job.ID)
If ($releases.length=0)
	DOC_AddLines($lines; "No release recorded.")
Else
	For ($i; 0; $releases.length-1)
		$block:=New collection()
		DOC_AddLines($block; "Authorised by "+$releases[$i].authorizer+" on "+String($releases[$i].releasedOn; "yyyy-MM-dd"))
		DOC_AddLines($block; $releases[$i].note)
		DOC_AddBlock($lines; $block)
	End for
End if
$data.lines:=$lines
$data.detailTitle:="Work order details"
$result:=DOC_Render("WorkOrder"; $data; $path)
