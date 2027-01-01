var $vehicle : cs.VehiclesEntity
Case of
	: (FORM Event.code=On Load)
		$vehicle:=ds.Vehicles.get(Form.vehicleID)
		If ($vehicle#Null)
			Form.vehicleTitle:=$vehicle.assetCode+" / "+$vehicle.description
			Form.reading:=$vehicle.odometer
			Form.hours:=$vehicle.engineHours
			Form.serviceDate:=Current date
			Form.reference:=""
			Form.feedback:=""
		Else
			Form.feedback:="Vehicle not found."
		End if
End case
