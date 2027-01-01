//%attributes = {"invisible":true}
var $inventory : cs.InventoryService
var $part : cs.PartsEntity
var $result : Object
var $window : Integer
If (Not(SEED_Ensure()))
	QUIT 4D
	return
End if
$inventory:=cs.InventoryService.new()
$part:=ds.Parts.query("partCode = :1"; "BR-100")[0]
$result:=$inventory.receive($part.ID; 5; "Synthetic delivery"; "capture-delivery")
If (Not($result.ok))
	File("/PACKAGE/Data/capture-error.log").setText($result.message)
	QUIT 4D
	return
End if
$window:=Open form window("Inventory"; Plain form window)
SET WINDOW RECT(80; 70; 880; 690)
DIALOG("Inventory"; New object("capturePath"; "/PACKAGE/docs/screenshots/runtime-inventory.png"); *)
CALL FORM($window; Formula(CAPTURE_Queue))
