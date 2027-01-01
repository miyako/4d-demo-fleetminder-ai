var $data : Object
var $window : Integer
If (Form.selected=Null)
	Form.feedback:="Select a job first."
	return
End if
$data:=New object("jobID"; Form.selected.ID)
$window:=Open form window("JobTasks"; Plain form window)
DIALOG("JobTasks"; $data; *)
