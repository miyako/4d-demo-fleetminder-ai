Function record($vehicleID : Integer; $reading : Integer; $hours : Integer; $note : Text) -> $result : Object
$result:=This.apply($vehicleID; $reading; $hours; $note; False)

Function correct($vehicleID : Integer; $reading : Integer; $hours : Integer; $note : Text) -> $result : Object
var $user : Text
$user:=Current system user
If ((Length(Trim($user))=0) | (ds.UserRoles.query("systemUser = :1 and role = :2"; $user; "Supervisor").length#1))
	return New object("ok"; False; "message"; "The current operating system user is not a demo supervisor.")
End if
$result:=This.apply($vehicleID; $reading; $hours; $note; True)

Function apply($vehicleID : Integer; $reading : Integer; $hours : Integer; $note : Text; $correction : Boolean) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $event : cs.MeterEventsEntity
var $status : Object
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Meter reading was not recorded.")
If ((Length(Trim($note))=0) | (Length($note)>120))
	$result.message:="Enter a source or note of up to 120 characters."
	return $result
End if
If (($reading<0) | ($hours<0))
	$result.message:="Meter readings cannot be negative."
	return $result
End if
$vehicle:=ds.Vehicles.get($vehicleID)
If ($vehicle=Null)
	$result.message:="Select a vehicle."
	return $result
End if
Try
	$status:=$vehicle.lock()
	If (Not($status.success))
		$result.message:="The vehicle is being changed by another process."
		return $result
	End if
	$locked:=True
	$status:=$vehicle.reload()
	If (Not($status.success))
		throw(1001; "Could not reload vehicle: "+String($status.statusText))
	End if
	If ((Not($correction)) & (($reading<$vehicle.odometer) | ($hours<$vehicle.engineHours)))
		$result.message:="Meter readings cannot go backwards."
		$vehicle.unlock()
		return $result
	End if
	If (($reading=$vehicle.odometer) & ($hours=$vehicle.engineHours))
		$result.message:="At least one meter must increase."
		$vehicle.unlock()
		return $result
	End if
	ds.startTransaction()
	$inTransaction:=True
	$event:=ds.MeterEvents.new()
	$event.vehicleID:=$vehicleID
	$event.odometer:=$reading
	$event.engineHours:=$hours
	$event.previousOdometer:=$vehicle.odometer
	$event.previousHours:=$vehicle.engineHours
	$event.recordedBy:=Current system user
	$event.recordedOn:=Current date
	$event.source:="Manual"
	If ($correction)
		$event.source:="Correction"
	End if
	$event.note:=$note
	$status:=$event.save()
	If (Not($status.success))
		throw(1002; "Could not save reading: "+String($status.statusText))
	End if
	$vehicle.odometer:=$reading
	$vehicle.engineHours:=$hours
	$status:=$vehicle.save()
	If (Not($status.success))
		throw(1003; "Could not update vehicle: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$vehicle.unlock()
		$result.message:="The reading could not be committed."
		return $result
	End if
	$inTransaction:=False
	$vehicle.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Meter reading recorded."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$vehicle.unlock()
	End if
	$result.message:="Meter reading failed: "+String(Last errors[0].message)
End try
