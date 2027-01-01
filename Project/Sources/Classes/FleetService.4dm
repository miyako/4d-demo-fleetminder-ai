Function register($asset : Text; $description : Text; $department : Text; $qualification : Text; $usageClass : Text; $energyType : Text; $odometer : Integer; $engineHours : Integer) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $meter : cs.MeterEventsEntity
var $status : Object
var $inTransaction : Boolean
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
	ds.startTransaction()
	$inTransaction:=True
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
		ds.cancelTransaction()
		$inTransaction:=False
		$result.message:="Vehicle save failed: "+String($status.statusText)
		return $result
	End if
	$meter:=ds.MeterEvents.new()
	$meter.vehicleID:=$vehicle.ID
	$meter.odometer:=$odometer
	$meter.engineHours:=$engineHours
	$meter.previousOdometer:=$odometer
	$meter.previousHours:=$engineHours
	$meter.recordedOn:=Current date
	$meter.source:="Registration"
	$meter.note:="Opening meter reading"
	$meter.recordedBy:=Current system user
	$status:=$meter.save()
	If (Not($status.success))
		throw(1001; "Opening meter save failed: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$result.message:="Vehicle registration could not be committed."
		return $result
	End if
	$inTransaction:=False
	$result.ok:=True
	$result.vehicleID:=$vehicle.ID
	$result.message:="Vehicle registered. Verify its service history in the planner."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	$result.message:="Vehicle registration failed: "+String(Last errors[0].message)
End try

Function recordProfile($vehicleID : Integer; $ownership : Text; $specification : Text; $warrantyUntil : Date; $warrantyReference : Text) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $profile : cs.VehicleProfilesEntity
var $status : Object
var $user : Text
$result:=New object("ok"; False; "message"; "Vehicle details were not saved.")
$ownership:=Trim($ownership)
$specification:=Trim($specification)
$warrantyReference:=Trim($warrantyReference)
$user:=Current system user
If ((Length($ownership)=0) | (Length($ownership)>80) | (Length($specification)=0) | (Length($specification)>255) | (Length($warrantyReference)>120) | (Length(Trim($user))=0))
	$result.message:="Enter ownership and specification details."
	return $result
End if
If (($warrantyUntil#!00-00-00!) & (Length($warrantyReference)=0))
	$result.message:="Enter a warranty reference when a warranty date is provided."
	return $result
End if
$vehicle:=ds.Vehicles.get($vehicleID)
If ($vehicle=Null)
	$result.message:="Select a vehicle."
	return $result
End if
Try
	$profile:=ds.VehicleProfiles.new()
	$profile.vehicleID:=$vehicle.ID
	$profile.ownership:=$ownership
	$profile.specification:=$specification
	$profile.warrantyUntil:=$warrantyUntil
	$profile.warrantyReference:=$warrantyReference
	$profile.recordedOn:=Current date
	$profile.recordedBy:=$user
	$status:=$profile.save()
	If (Not($status.success))
		throw(1001; "Could not save vehicle details: "+String($status.statusText))
	End if
	$result.ok:=True
	$result.message:="Vehicle details saved as a new historical version."
Catch
	$result.message:="Vehicle details failed: "+String(Last errors[0].message)
End try
