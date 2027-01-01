var $data : Object
var $window : Integer
$data:=New object("vehicleID"; 0)
If (Form.selected#Null)
	$data.vehicleID:=Form.selected.ID
End if
$window:=Open form window("Reports"; Plain form window)
DIALOG("Reports"; $data; *)
