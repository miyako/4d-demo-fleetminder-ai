var $inventory : cs.InventoryService
var $result : Object
If (Form.selectedReservation=Null)
	Form.feedback:="Select a reservation."
Else
	$inventory:=cs.InventoryService.new()
	$result:=$inventory.finishReservation(Form.selectedReservation.ID; "Issue"; Form.unitPence)
	Form.feedback:=$result.message
	If ($result.ok)
		Form.reservations:=ds.Reservations.query("jobID = :1 and state = :2"; Form.jobID; "Reserved").orderBy("ID")
	End if
End if
