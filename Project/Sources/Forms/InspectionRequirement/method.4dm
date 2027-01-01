var $vehicle : cs.VehiclesEntity
Case of
	: (FORM Event.code=On Load)
		$vehicle:=ds.Vehicles.get(Form.vehicleID)
		Form.kind:=""
		Form.dueOn:=Current date+30
		Form.reason:=""
		Form.feedback:=""
		If ($vehicle#Null)
			Form.vehicleTitle:=$vehicle.assetCode+" / "+$vehicle.description
		Else
			Form.feedback:="Vehicle not found."
		End if
End case
