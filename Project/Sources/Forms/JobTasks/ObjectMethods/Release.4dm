var $service : cs.ReleaseService
var $result : Object
$service:=cs.ReleaseService.new()
$result:=$service.release(Form.jobID; Form.outcome)
Form.feedback:=$result.message
If ($result.ok)
	Form.tasks:=ds.JobTasks.query("jobID = :1"; Form.jobID).orderBy("ID").toCollection()
	Form.outcome:=""
End if
