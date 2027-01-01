var $data : Object
var $window : Integer
If (Form.selected=Null)
	Form.feedback:="Select a vehicle first."
	return
End if
$data:=New object("vehicleID"; Form.selected.ID)
$window:=Open form window("Fuel"; Plain form window)
DIALOG("Fuel"; $data; *)
