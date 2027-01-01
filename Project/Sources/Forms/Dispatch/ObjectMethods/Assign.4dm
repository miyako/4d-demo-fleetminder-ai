var $result : Object
var $service : cs.AssignmentService
If (Form.selectedDriver=Null)
	Form.feedback:="Select a driver."
Else
	$service:=cs.AssignmentService.new()
	$result:=$service.assign(Form.vehicleID; Form.selectedDriver.ID; Form.route; Form.department; Form.shift; Form.interruptedID)
	Form.feedback:=$result.message
	If ($result.ok)
		Form.drivers:=ds.Drivers.all().orderBy("fullName")
	End if
End if
