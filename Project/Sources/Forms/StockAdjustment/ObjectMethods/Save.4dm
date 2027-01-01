var $service : cs.InventoryService
var $result : Object
$service:=cs.InventoryService.new()
$result:=$service.adjust(Form.partID; Form.quantity; Form.reason; Form.operationID)
Form.feedback:=$result.message
If ($result.ok)
	Form.operationID:=Generate UUID
	Form.reason:=""
	Form.quantity:=0
End if
