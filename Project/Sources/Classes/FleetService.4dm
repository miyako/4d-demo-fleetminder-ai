Function register($asset : Text; $description : Text; $department : Text; $qualification : Text; $usageClass : Text; $energyType : Text; $odometer : Integer; $engineHours : Integer) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $status : Object
$result:=New object("ok"; False; "message"; "Vehicle was not registered.")
$asset:=Uppercase(Trim($asset))
$description:=Trim($description)
$department:=Trim($department)
If ((Length($asset)=0) | (Length($asset)>30) | (Length($description)=0) | (Length($description)>120) | (Length($department)=0) | (Length($department)>80))
	$result.message:="Enter a valid asset code, description and department."
	return $result
End if
If (($qualification#"Car") & ($qualification#"HGV"))
	$result.message:="Qualification must be Car or HGV."
	return $result
End if
If (($usageClass#"Standard") & ($usageClass#"Heavy"))
	$result.message:="Usage class must be Standard or Heavy."
	return $result
End if
If (($energyType#"Diesel") & ($energyType#"Petrol") & ($energyType#"Electric"))
	$result.message:="Energy type must be Diesel, Petrol or Electric."
	return $result
End if
If (($odometer<0) | ($engineHours<0))
	$result.message:="Meter readings cannot be negative."
	return $result
End if
If (ds.Vehicles.query("assetCode = :1"; $asset).length>0)
	$result.message:="That asset code is already registered."
	return $result
End if
Try
	$vehicle:=ds.Vehicles.new()
	$vehicle.assetCode:=$asset
	$vehicle.description:=$description
	$vehicle.department:=$department
	$vehicle.qualification:=$qualification
	$vehicle.usageClass:=$usageClass
	$vehicle.energyType:=$energyType
	$vehicle.odometer:=$odometer
	$vehicle.engineHours:=$engineHours
	$vehicle.status:="Available"
	If ($usageClass="Heavy")
		$vehicle.serviceDays:=180
		$vehicle.serviceDistance:=10000
		$vehicle.serviceHours:=500
	Else
		$vehicle.serviceDays:=365
		$vehicle.serviceDistance:=15000
		$vehicle.serviceHours:=1000
	End if
	$status:=$vehicle.save()
	If (Not($status.success))
		$result.message:="Vehicle save failed: "+String($status.statusText)
		return $result
	End if
	$result.ok:=True
	$result.vehicleID:=$vehicle.ID
	$result.message:="Vehicle registered. Verify its service history in the planner."
Catch
	$result.message:="Vehicle registration failed: "+String(Last errors[0].message)
End try
