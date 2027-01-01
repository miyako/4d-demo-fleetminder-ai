//%attributes = {"invisible":true}
var $window : Integer
If (Not(SEED_Ensure()))
	QUIT 4D
	return
End if
SET APPLICATION COLOR SCHEME("dark")
$window:=Open form window("FleetBoard"; Plain form window)
SET WINDOW RECT(80; 70; 1210; 790)
DIALOG("FleetBoard"; New object("capturePath"; "/PACKAGE/docs/screenshots/runtime-fleet-board-dark.png"); *)
CALL FORM($window; Formula(CAPTURE_Queue))
