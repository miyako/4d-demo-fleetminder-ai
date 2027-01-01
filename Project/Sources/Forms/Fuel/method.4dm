var $vehicle : cs.VehiclesEntity
Case of
	: (FORM Event.code=On Load)
		$vehicle:=ds.Vehicles.get(Form.vehicleID)
		If ($vehicle=Null)
			Form.feedback:="Vehicle not found."
		Else
			Form.vehicleTitle:=$vehicle.assetCode+" / "+$vehicle.description+" / "+$vehicle.energyType
			Form.reading:=$vehicle.odometer
			Form.quantity:=0
			Form.cost:=0
			Form.operationID:=Generate UUID
			FUEL_Refresh
		End if
End case
