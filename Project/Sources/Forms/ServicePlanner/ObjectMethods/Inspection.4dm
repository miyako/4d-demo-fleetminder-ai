var $data : Object
var $window : Integer
If (Form.selected=Null)
	ALERT("Select a vehicle first.")
	return
End if
$data:=New object("vehicleID"; Form.selected.vehicleID)
$window:=Open form window("Inspection"; Plain form window)
DIALOG("Inspection"; $data; *)
