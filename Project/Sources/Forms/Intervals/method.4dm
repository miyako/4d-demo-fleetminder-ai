var $vehicle : cs.VehiclesEntity
Case of
	: (FORM Event.code=On Load)
		$vehicle:=ds.Vehicles.get(Form.vehicleID)
		Form.reason:=""
		Form.feedback:=""
		If ($vehicle#Null)
			Form.vehicleTitle:=$vehicle.assetCode+" / "+$vehicle.description
			Form.days:=$vehicle.serviceDays
			Form.distance:=$vehicle.serviceDistance
			Form.hours:=$vehicle.serviceHours
		Else
			Form.feedback:="Vehicle not found."
		End if
End case
