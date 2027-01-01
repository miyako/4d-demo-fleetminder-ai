var $inventory : cs.InventoryService
If (Form.selected#Null)
	$inventory:=cs.InventoryService.new()
	Form.feedback:="Available: "+String($inventory.available(Form.selected.ID))
End if
