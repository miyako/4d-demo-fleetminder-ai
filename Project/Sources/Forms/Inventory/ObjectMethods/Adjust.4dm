var $window : Integer
If (Form.selected=Null)
	Form.feedback:="Select a part first."
	return
End if
$window:=Open form window("StockAdjustment"; Plain form window)
DIALOG("StockAdjustment"; New object("partID"; Form.selected.ID); *)
