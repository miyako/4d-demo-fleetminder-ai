//%attributes = {"invisible":true}
var $vehicle : cs.VehiclesEntity
var $service : cs.MaintenanceService
var $result : Object
var $window : Integer
If (Not(SEED_Ensure()))
	QUIT 4D
	return
End if
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$service:=cs.MaintenanceService.new()
$result:=$service.plan($vehicle.ID; Current date+7; "Scheduled preventive service")
If (Not($result.ok))
	File("/PACKAGE/Data/capture-error.log").setText($result.message)
	QUIT 4D
	return
End if
$window:=Open form window("ServicePlan"; Plain form window)
SET WINDOW RECT(80; 70; 820; 630)
DIALOG("ServicePlan"; New object("vehicleID"; $vehicle.ID; "capturePath"; "/PACKAGE/docs/screenshots/runtime-service-plan.png"); *)
CALL FORM($window; Formula(CAPTURE_Queue))
