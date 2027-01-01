var $inventory : cs.InventoryService
var $result : Object
If (Form.selected=Null)
	Form.feedback:="Select a part."
Else
	$inventory:=cs.InventoryService.new()
	$result:=$inventory.reserve(Form.selected.ID; Form.jobID; Form.quantity; Form.reserveOperationID)
	Form.feedback:=$result.message
	If ($result.ok)
		Form.reservations:=ds.Reservations.query("jobID = :1 and state = :2"; Form.jobID; "Reserved").orderBy("ID")
	End if
End if
