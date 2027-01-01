//%attributes = {"invisible":true}
var $vehicle : cs.VehiclesEntity
var $maintenance : cs.MaintenanceService
var $scheduler : cs.ScheduleService
var $result : Object
var $window : Integer
If (Not(SEED_Ensure()))
	QUIT 4D
	return
End if
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$maintenance:=cs.MaintenanceService.new()
$result:=$maintenance.plan($vehicle.ID; Current date+7; "Scheduled preventive service")
If (Not($result.ok))
	File("/PACKAGE/Data/capture-error.log").setText($result.message)
	QUIT 4D
	return
End if
$scheduler:=cs.ScheduleService.new()
$result:=$scheduler.bookService($vehicle.ID; ds.Bays.query("name = :1"; "Bay 1")[0].ID; ds.Mechanics.query("name = :1"; "Sidney Khan")[0].ID)
If (Not($result.ok))
	File("/PACKAGE/Data/capture-error.log").setText($result.message)
	QUIT 4D
	return
End if
$window:=Open form window("ServiceCapacity"; Plain form window)
SET WINDOW RECT(80; 70; 820; 600)
DIALOG("ServiceCapacity"; New object("vehicleID"; $vehicle.ID; "capturePath"; "/PACKAGE/docs/screenshots/runtime-service-capacity.png"); *)
CALL FORM($window; Formula(CAPTURE_Queue))
