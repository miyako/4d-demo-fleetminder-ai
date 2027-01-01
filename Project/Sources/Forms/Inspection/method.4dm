var $vehicle : cs.VehiclesEntity
Case of
	: (FORM Event.code=On Load)
		$vehicle:=ds.Vehicles.get(Form.vehicleID)
		If ($vehicle#Null)
			Form.vehicleTitle:=$vehicle.assetCode+" / "+$vehicle.description
			Form.kind:=""
			Form.outcome:="Pass"
			Form.inspectedOn:=Current date
			Form.nextDue:=Current date+365
			Form.evidence:=""
			Form.feedback:=""
		Else
			Form.feedback:="Vehicle not found."
		End if
End case
