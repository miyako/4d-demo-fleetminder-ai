//%attributes = {"invisible":true}
var $vehicle : cs.VehiclesEntity
var $inspections : cs.InspectionService
var $result : Object
var $window : Integer
If (Not(SEED_Ensure()))
	QUIT 4D
	return
End if
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-203")[0]
$inspections:=cs.InspectionService.new()
$result:=$inspections.setRequirement($vehicle.ID; "Statutory"; Current date-1; "Synthetic deadline")
If (Not($result.ok))
	File("/PACKAGE/Data/capture-error.log").setText($result.message)
	QUIT 4D
	return
End if
$window:=Open form window("FleetSearch"; Plain form window)
SET WINDOW RECT(80; 70; 980; 710)
DIALOG("FleetSearch"; New object("capturePath"; "/PACKAGE/docs/screenshots/runtime-fleet-search.png"); *)
CALL FORM($window; Formula(CAPTURE_Queue))
