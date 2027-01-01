var $vehicle : cs.VehiclesEntity
var $interrupted : cs.AssignmentsEntity
If (FORM Event.code=On Load)
	FORM GOTO PAGE(1; *)
	Form.drivers:=ds.Drivers.all().orderBy("fullName")
	Form.route:=""
	Form.department:=""
	Form.shift:=""
	If (Undefined(Form.interruptedID))
		Form.interruptedID:=0
	End if
	$vehicle:=ds.Vehicles.get(Form.vehicleID)
	If ($vehicle#Null)
		Form.department:=$vehicle.department
	End if
	If (Form.interruptedID>0)
		$interrupted:=ds.Assignments.get(Form.interruptedID)
		If ($interrupted#Null)
			Form.route:=$interrupted.route
			Form.department:=$interrupted.department
			Form.shift:=$interrupted.shift
		End if
	End if
	Form.feedback:="Choose a driver and enter task, department and shift."
End if
