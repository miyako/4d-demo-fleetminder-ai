var $service : cs.WorkshopService
var $result : Object
If (Form.selected=Null)
	Form.feedback:="Select a task first."
	return
End if
$service:=cs.WorkshopService.new()
$result:=$service.completeTask(Form.selected.ID; Form.outcome)
Form.feedback:=$result.message
If ($result.ok)
	Form.tasks:=ds.JobTasks.query("jobID = :1"; Form.jobID).orderBy("ID").toCollection()
	Form.selected:=Null
	Form.outcome:=""
End if
