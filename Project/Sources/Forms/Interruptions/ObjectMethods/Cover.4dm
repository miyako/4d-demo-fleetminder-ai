var $window : Integer
If (Form.selected=Null)
	ALERT("Select an interrupted route first.")
	return
End if
If (Form.selected.coverage="Covered")
	ALERT("This route already has a replacement.")
	return
End if
$window:=Open form window("CoverRoute"; Plain form window)
DIALOG("CoverRoute"; New object("interruptedID"; Form.selected.ID); *)
