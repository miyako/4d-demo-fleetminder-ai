//%attributes = {"invisible":true}
var $vehicle : cs.VehiclesEntity
var $driver : cs.DriversEntity
var $assignment : cs.AssignmentsEntity
var $assignments : cs.AssignmentService
var $defects : cs.DefectService
var $result : Object
var $window : Integer
If (Not(SEED_Ensure()))
	QUIT 4D
	return
End if
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$driver:=ds.Drivers.query("fullName = :1"; "Alex Morgan")[0]
$assignments:=cs.AssignmentService.new()
$result:=$assignments.assign($vehicle.ID; $driver.ID; "North collection"; "Waste"; "Morning"; 0)
If (Not($result.ok))
	File("/PACKAGE/Data/capture-error.log").setText($result.message)
	QUIT 4D
	return
End if
$defects:=cs.DefectService.new()
$result:=$defects.reportCritical($vehicle.ID; "Brake pedal travel"; $vehicle.odometer+10)
If (Not($result.ok))
	File("/PACKAGE/Data/capture-error.log").setText($result.message)
	QUIT 4D
	return
End if
$assignment:=ds.Assignments.query("state = :1"; "Interrupted")[0]
$window:=Open form window("CoverRoute"; Plain form window)
SET WINDOW RECT(80; 70; 820; 550)
DIALOG("CoverRoute"; New object("interruptedID"; $assignment.ID; "capturePath"; "/PACKAGE/docs/screenshots/runtime-route-cover.png"); *)
CALL FORM($window; Formula(CAPTURE_Queue))
