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
