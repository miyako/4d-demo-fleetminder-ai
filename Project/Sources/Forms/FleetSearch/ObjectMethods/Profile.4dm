var $window : Integer
If (Form.selected=Null)
	Form.feedback:="Select a vehicle first."
	return
End if
$window:=Open form window("VehicleProfile"; Plain form window)
DIALOG("VehicleProfile"; New object("vehicleID"; Form.selected.ID); *)
