//%attributes = {"invisible":true}
var $vehicle : cs.VehiclesEntity
var $job : cs.JobsEntity
var $defects : cs.DefectService
var $scheduler : cs.ScheduleService
var $result : Object
var $window : Integer
If (Not(SEED_Ensure()))
	QUIT 4D
	return
End if
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-101")[0]
$defects:=cs.DefectService.new()
$result:=$defects.reportCritical($vehicle.ID; "Brake pedal travel"; $vehicle.odometer+10)
If (Not($result.ok))
	File("/PACKAGE/Data/capture-error.log").setText($result.message)
	QUIT 4D
	return
End if
$job:=ds.Jobs.query("vehicleID = :1"; $vehicle.ID)[0]
$scheduler:=cs.ScheduleService.new()
$result:=$scheduler.book($job.ID; ds.Bays.query("name = :1"; "Heavy bay")[0].ID; ds.Mechanics.query("name = :1"; "Charlie James")[0].ID; Current date)
If (Not($result.ok))
	File("/PACKAGE/Data/capture-error.log").setText($result.message)
	QUIT 4D
	return
End if
$result:=$scheduler.estimate($job.ID; Current date+2; "Parts and inspection")
If (Not($result.ok))
	File("/PACKAGE/Data/capture-error.log").setText($result.message)
	QUIT 4D
	return
End if
$window:=Open form window("Schedule"; Plain form window)
SET WINDOW RECT(80; 40; 880; 900)
DIALOG("Schedule"; New object("jobID"; $job.ID; "capturePath"; "/PACKAGE/docs/screenshots/runtime-workshop-capacity.png"); *)
CALL FORM($window; Formula(CAPTURE_Queue))
