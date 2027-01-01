var $window : Integer
var $preference : Object
$preference:=PREF_Read("/PACKAGE/Settings/appearance.json")
SET APPLICATION COLOR SCHEME($preference.theme)
If (Not($preference.ok))
	ALERT($preference.message)
End if
If (Not(SEED_Ensure()))
	ALERT("FleetMinder could not initialise the demonstration data. Existing records were not overwritten.")
	QUIT 4D
End if
$window:=Open form window("FleetBoard"; Plain form window)
SET WINDOW RECT(80; 70; 1210; 790)
DIALOG("FleetBoard"; New object())
CLOSE WINDOW($window)
QUIT 4D
