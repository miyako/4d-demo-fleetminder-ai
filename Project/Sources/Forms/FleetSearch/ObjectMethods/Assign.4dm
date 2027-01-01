var $window : Integer
If (Form.selected=Null)
	Form.feedback:="Select a vehicle first."
	return
End if
$window:=Open form window("Dispatch"; Plain form window)
DIALOG("Dispatch"; New object("vehicleID"; Form.selected.ID); *)
