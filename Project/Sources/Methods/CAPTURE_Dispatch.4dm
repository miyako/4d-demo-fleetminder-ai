//%attributes = {"invisible":true}
var $vehicle : cs.VehiclesEntity
var $window : Integer
If (Not(SEED_Ensure()))
	QUIT 4D
	return
End if
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$window:=Open form window("Dispatch"; Plain form window)
SET WINDOW RECT(80; 70; 720; 650)
DIALOG("Dispatch"; New object("vehicleID"; $vehicle.ID; "capturePath"; "/PACKAGE/docs/screenshots/runtime-dispatch.png"); *)
CALL FORM($window; Formula(CAPTURE_Queue))
