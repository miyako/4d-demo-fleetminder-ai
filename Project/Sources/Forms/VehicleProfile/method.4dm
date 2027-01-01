var $vehicle : cs.VehiclesEntity
var $profiles : cs.VehicleProfilesSelection
var $profile : cs.VehicleProfilesEntity
Case of
	: (FORM Event.code=On Load)
		$vehicle:=ds.Vehicles.get(Form.vehicleID)
		Form.ownership:=""
		Form.specification:=""
		Form.warrantyUntil:=!00-00-00!
		Form.warrantyReference:=""
		Form.feedback:=""
		If ($vehicle#Null)
			Form.vehicleTitle:=$vehicle.assetCode+" / "+$vehicle.description
			$profiles:=ds.VehicleProfiles.query("vehicleID = :1"; $vehicle.ID).orderBy("ID desc")
			If ($profiles.length>0)
				$profile:=$profiles[0]
				Form.ownership:=$profile.ownership
				Form.specification:=$profile.specification
				Form.warrantyUntil:=$profile.warrantyUntil
				Form.warrantyReference:=$profile.warrantyReference
			End if
		Else
			Form.feedback:="Vehicle not found."
		End if
End case
