Function due($vehicleID : Integer; $asOf : Date) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $records : cs.ServiceRecordsSelection
var $last : cs.ServiceRecordsEntity
var $nextDate : Date
var $nextDistance; $nextHours : Integer
$result:=New object("ok"; False; "message"; "Service status is unavailable.")
$vehicle:=ds.Vehicles.get($vehicleID)
If ($vehicle=Null)
	$result.message:="Vehicle not found."
	return $result
End if
If (($vehicle.serviceDays<=0) | ($vehicle.serviceDistance<=0) | ($vehicle.serviceHours<=0) | (Length(Trim($vehicle.usageClass))=0))
	$result.message:="Service intervals are not configured."
	return $result
End if
$records:=ds.ServiceRecords.query("vehicleID = :1 and verified = :2 and serviceDate <= :3"; $vehicleID; True; $asOf).orderBy("serviceDate desc, ID desc")
If ($records.length=0)
	$result.message:="No verified service record."
	return $result
End if
$last:=$records[0]
If (($last.reading>$vehicle.odometer) | ($last.engineHours>$vehicle.engineHours))
	$result.message:="Service reading exceeds the current meter."
	return $result
End if
$nextDate:=$last.serviceDate+$vehicle.serviceDays
$nextDistance:=$last.reading+$vehicle.serviceDistance
$nextHours:=$last.engineHours+$vehicle.serviceHours
$result.ok:=True
$result.message:="Service status calculated."
$result.nextDate:=$nextDate
$result.nextDistance:=$nextDistance
$result.nextHours:=$nextHours
$result.dueByDate:=($asOf>=$nextDate)
$result.dueByDistance:=($vehicle.odometer>=$nextDistance)
$result.dueByHours:=($vehicle.engineHours>=$nextHours)
$result.due:=$result.dueByDate | $result.dueByDistance | $result.dueByHours

Function recordVerified($vehicleID : Integer; $date : Date; $reading : Integer; $hours : Integer; $reference : Text) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $last : cs.ServiceRecordsSelection
var $record : cs.ServiceRecordsEntity
var $status : Object
var $user : Text
var $locked : Boolean
$result:=New object("ok"; False; "message"; "Service record was not saved.")
$user:=Current system user
If ((Length(Trim($user))=0) | (ds.UserRoles.query("systemUser = :1 and role = :2"; $user; "Supervisor").length#1))
	$result.message:="Only an authorised supervisor can verify a service."
	return $result
End if
If (($date=!00-00-00!) | ($date>Current date) | (Length(Trim($reference))=0) | (Length($reference)>120) | ($reading<0) | ($hours<0))
	$result.message:="Enter a valid service date, readings and evidence reference."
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
	If (($reading>$vehicle.odometer) | ($hours>$vehicle.engineHours))
		$result.message:="Service readings cannot exceed the current vehicle meters."
		$vehicle.unlock()
		return $result
	End if
	$last:=ds.ServiceRecords.query("vehicleID = :1 and verified = :2"; $vehicle.ID; True).orderBy("serviceDate desc, ID desc")
	If ($last.length>0)
		If (($date<=$last[0].serviceDate) | ($reading<$last[0].reading) | ($hours<$last[0].engineHours))
			$result.message:="Service date and readings must follow the latest verified record."
			$vehicle.unlock()
			return $result
		End if
	End if
	$record:=ds.ServiceRecords.new()
	$record.vehicleID:=$vehicle.ID
	$record.serviceDate:=$date
	$record.reading:=$reading
	$record.engineHours:=$hours
	$record.verified:=True
	$record.verifiedBy:=$user
	$record.reference:=Trim($reference)
	$status:=$record.save()
	If (Not($status.success))
		throw(1002; "Service save failed: "+String($status.statusText))
	End if
	$vehicle.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Verified service recorded."
Catch
	If ($locked)
		$vehicle.unlock()
	End if
	$result.message:="Service verification failed: "+String(Last errors[0].message)
End try

Function setIntervals($vehicleID : Integer; $days : Integer; $distance : Integer; $hours : Integer; $reason : Text) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $event : cs.IntervalEventsEntity
var $status : Object
var $user : Text
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Service intervals were not changed.")
$user:=Current system user
$reason:=Trim($reason)
If ((Length(Trim($user))=0) | (ds.UserRoles.query("systemUser = :1 and role = :2"; $user; "Supervisor").length#1))
	$result.message:="Only a demo supervisor can change service intervals."
	return $result
End if
If (($days<=0) | ($days>3650) | ($distance<=0) | ($distance>1000000) | ($hours<=0) | ($hours>1000000) | (Length($reason)=0) | (Length($reason)>200))
	$result.message:="Enter positive intervals and a reason."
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
	If (($vehicle.serviceDays=$days) & ($vehicle.serviceDistance=$distance) & ($vehicle.serviceHours=$hours))
		$vehicle.unlock()
		$result.ok:=True
		$result.message:="These intervals are already configured."
		return $result
	End if
	ds.startTransaction()
	$inTransaction:=True
	$event:=ds.IntervalEvents.new()
	$event.vehicleID:=$vehicle.ID
	$event.oldDays:=$vehicle.serviceDays
	$event.oldDistance:=$vehicle.serviceDistance
	$event.oldHours:=$vehicle.serviceHours
	$event.newDays:=$days
	$event.newDistance:=$distance
	$event.newHours:=$hours
	$event.reason:=$reason
	$event.recordedBy:=$user
	$event.recordedOn:=Current date
	$status:=$event.save()
	If (Not($status.success))
		throw(1002; "Could not save interval history: "+String($status.statusText))
	End if
	$vehicle.serviceDays:=$days
	$vehicle.serviceDistance:=$distance
	$vehicle.serviceHours:=$hours
	$status:=$vehicle.save()
	If (Not($status.success))
		throw(1003; "Could not update intervals: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$vehicle.unlock()
		$result.message:="The interval change could not be committed."
		return $result
	End if
	$inTransaction:=False
	$vehicle.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Service intervals updated."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$vehicle.unlock()
	End if
	$result.message:="Interval change failed: "+String(Last errors[0].message)
End try
