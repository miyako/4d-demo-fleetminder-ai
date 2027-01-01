var $inventory : cs.InventoryService
var $result : Object
If (Form.selected=Null)
	Form.feedback:="Select a part."
Else
	$inventory:=cs.InventoryService.new()
	$result:=$inventory.issue(Form.selected.ID; Form.jobID; Form.quantity; Form.unitPence; Form.operationID)
	Form.feedback:=$result.message
End if
