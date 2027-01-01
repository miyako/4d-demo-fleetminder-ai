var $window : Integer
If (Form.selected=Null)
	Form.feedback:="Select a workshop job first."
Else
	$window:=Open form window("IssueParts"; Plain form window)
	DIALOG("IssueParts"; New object("jobID"; Form.selected.ID); *)
End if
