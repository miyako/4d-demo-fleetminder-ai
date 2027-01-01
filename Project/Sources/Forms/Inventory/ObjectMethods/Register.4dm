var $inventory : cs.InventoryService
var $result : Object
$inventory:=cs.InventoryService.new()
$result:=$inventory.registerPart(Form.code; Form.description)
Form.feedback:=$result.message
If ($result.ok)
	Form.rows:=INVENTORY_Rows()
	Form.code:=""
	Form.description:=""
End if
