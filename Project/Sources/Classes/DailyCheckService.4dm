Function record($vehicleID : Integer; $driverID : Integer; $outcome : Text; $note : Text; $attachmentRef : Text; $reading : Integer; $hours : Integer) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $reporter; $lockedDriver : cs.DriversEntity
var $check : cs.DailyChecksEntity
var $defect : cs.DefectsEntity
var $meter : cs.MeterEventsEntity
var $defects : cs.DefectService
var $status; $hold : Object
var $user : Text
var $vehicleLocked; $driverLocked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Daily check was not recorded.")
$user:=Current system user
$note:=Trim($note)
$attachmentRef:=Trim($attachmentRef)
If (($outcome#"Pass") & ($outcome#"Concern") & ($outcome#"Critical"))
	$result.message:="Outcome must be Pass, Concern or Critical."
	return $result
End if
If ((Length($note)=0) | (Length($note)>200) | (Length($attachmentRef)>200) | (Length(Trim($user))=0))
	$result.message:="Enter a note and a valid optional attachment reference."
	return $result
End if
$vehicle:=ds.Vehicles.get($vehicleID)
$reporter:=ds.Drivers.get($driverID)
If (($vehicle=Null) | ($reporter=Null))
	$result.message:="Select a vehicle and driver."
	return $result
End if
Try
	$status:=$vehicle.lock()
	If (Not($status.success))
		$result.message:="The vehicle is being changed by another process."
		return $result
	End if
	$vehicleLocked:=True
	$status:=$vehicle.reload()
	If (Not($status.success))
		throw(1001; "Could not reload vehicle: "+String($status.statusText))
	End if
	If (($reading<$vehicle.odometer) | ($hours<$vehicle.engineHours))
		$result.message:="Meter readings cannot be lower than the current values."
		$vehicle.unlock()
		return $result
	End if
	ds.startTransaction()
	$inTransaction:=True
	$check:=ds.DailyChecks.new()
	$check.vehicleID:=$vehicle.ID
	$check.driverID:=$reporter.ID
	$check.checkedOn:=Current date
	$check.outcome:=$outcome
	$check.note:=$note
	$check.attachmentRef:=$attachmentRef
	$check.reading:=$reading
	$check.engineHours:=$hours
	$check.recordedBy:=$user
	$status:=$check.save()
	If (Not($status.success))
		throw(1002; "Could not save daily check: "+String($status.statusText))
	End if
	If ($outcome="Critical")
		$defects:=cs.DefectService.new()
		$hold:=$defects.reportLocked($vehicle; $note; $reading; $hours; True)
		If (Not($hold.ok))
			throw(1003; "Could not place vehicle on hold: "+$hold.message)
		End if
		If (Not(Undefined($hold.lockedDriver)))
			$lockedDriver:=$hold.lockedDriver
			$driverLocked:=True
		End if
	Else
		If ($outcome="Concern")
			$defect:=ds.Defects.new()
			$defect.vehicleID:=$vehicle.ID
			$defect.description:=$note
			$defect.severity:="Minor"
			$defect.state:="Open"
			$defect.reportedOn:=Current date
			$defect.reading:=$reading
			$status:=$defect.save()
			If (Not($status.success))
				throw(1004; "Could not save concern: "+String($status.statusText))
			End if
		End if
		$meter:=ds.MeterEvents.new()
		$meter.vehicleID:=$vehicle.ID
		$meter.odometer:=$reading
		$meter.engineHours:=$hours
		$meter.previousOdometer:=$vehicle.odometer
		$meter.previousHours:=$vehicle.engineHours
		$meter.recordedOn:=Current date
		$meter.source:="Daily check"
		$meter.note:="Daily check "+String($check.ID)
		$meter.recordedBy:=$user
		$status:=$meter.save()
		If (Not($status.success))
			throw(1005; "Could not save meter history: "+String($status.statusText))
		End if
		$vehicle.odometer:=$reading
		$vehicle.engineHours:=$hours
		$status:=$vehicle.save()
		If (Not($status.success))
			throw(1006; "Could not update odometer: "+String($status.statusText))
		End if
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		If ($driverLocked)
			$lockedDriver.unlock()
		End if
		$vehicle.unlock()
		$result.message:="The daily check could not be committed."
		return $result
	End if
	$inTransaction:=False
	If ($driverLocked)
		$lockedDriver.unlock()
		$driverLocked:=False
	End if
	$vehicle.unlock()
	$vehicleLocked:=False
	$result.ok:=True
	$result.message:="Daily check recorded."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($driverLocked)
		$lockedDriver.unlock()
	End if
	If ($vehicleLocked)
		$vehicle.unlock()
	End if
	$result.message:="Daily check failed: "+String(Last errors[0].message)
End try
