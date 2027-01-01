var $window : Integer
If (Form.selected=Null)
	Form.feedback:="Select a vehicle first."
Else
	$window:=Open form window("DailyCheck"; Plain form window)
	DIALOG("DailyCheck"; New object("vehicleID"; Form.selected.ID); *)
End if
