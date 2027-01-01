var $service : cs.JobCostService
var $result : Object
$service:=cs.JobCostService.new()
$result:=$service.record(Form.jobID; Form.category; Form.description; Form.minutes; Form.ratePence; Form.amountPence; Form.operationID)
Form.feedback:=$result.message
If ($result.ok)
	Form.operationID:=Generate UUID
	Form.rows:=ds.JobCosts.query("jobID = :1"; Form.jobID).orderBy("ID desc")
End if
