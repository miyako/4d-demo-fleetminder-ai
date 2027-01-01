var $service : cs.AssignmentService
var $result : Object
If (Form.selected=Null)
	Form.feedback:="Select an active assignment."
	return
End if
$service:=cs.AssignmentService.new()
$result:=$service.complete(Form.selected.ID)
Form.feedback:=$result.message
If ($result.ok)
	Form.assignments:=ds.Assignments.query("state = :1"; "Active").orderBy("assignedOn desc")
	Form.selected:=Null
End if
