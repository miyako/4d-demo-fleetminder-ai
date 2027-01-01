var $window : Integer
If (Form.selected=Null)
	Form.feedback:="Select a workshop job first."
Else
	$window:=Open form window("JobCosts"; Plain form window)
	DIALOG("JobCosts"; New object("jobID"; Form.selected.ID); *)
End if
