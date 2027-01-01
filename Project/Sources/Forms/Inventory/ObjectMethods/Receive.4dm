var $inventory : cs.InventoryService
var $result : Object
If (Form.selected=Null)
	Form.feedback:="Select a part first."
	return
End if
$inventory:=cs.InventoryService.new()
$result:=$inventory.receive(Form.selected.ID; Form.quantity; Form.reference; Form.operationID)
Form.feedback:=$result.message
If ($result.ok)
	Form.operationID:=Generate UUID
	Form.rows:=INVENTORY_Rows()
	Form.reference:=""
End if
