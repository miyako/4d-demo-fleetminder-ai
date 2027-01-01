var $vehicle : cs.VehiclesEntity
Case of
	: (FORM Event.code=On Load)
		$vehicle:=ds.Vehicles.get(Form.vehicleID)
		Form.drivers:=ds.Drivers.all().orderBy("fullName")
		Form.outcome:="Pass"
		Form.note:=""
		Form.attachmentRef:=""
		Form.feedback:=""
		If ($vehicle#Null)
			Form.vehicleTitle:=$vehicle.assetCode+" / "+$vehicle.description
			Form.reading:=$vehicle.odometer
			Form.hours:=$vehicle.engineHours
		Else
			Form.feedback:="Vehicle not found."
		End if
End case
