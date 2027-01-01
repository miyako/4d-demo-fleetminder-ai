Function record($vehicleID : Integer; $reading : Integer; $centiKWh : Integer; $costPence : Integer; $operationID : Text) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $event : cs.EnergyEventsEntity
var $meter : cs.MeterEventsEntity
var $existing : cs.EnergyEventsSelection
var $status : Object
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Charging transaction was not recorded.")
If (($centiKWh<=0) | ($centiKWh>1000000) | ($costPence<=0) | ($costPence>100000000) | (Length(Trim($operationID))=0) | (Length($operationID)>60))
	$result.message:="Enter positive energy quantity and cost, and a valid operation ID."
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
	$existing:=ds.EnergyEvents.query("operationID = :1"; $operationID)
	If ($existing.length>0)
		$event:=$existing[0]
		If (($event.vehicleID=$vehicleID) & ($event.reading=$reading) & ($event.centiKWh=$centiKWh) & ($event.costPence=$costPence))
			$result.ok:=True
			$result.message:="This charging transaction was already recorded."
		Else
			$result.message:="The operation ID has already been used for another request."
		End if
		$vehicle.unlock()
		return $result
	End if
	If ($vehicle.energyType#"Electric")
		$result.message:="Charging transactions require an electric vehicle."
		$vehicle.unlock()
		return $result
	End if
	If ($reading<$vehicle.odometer)
		$result.message:="The reading cannot be lower than the current odometer."
		$vehicle.unlock()
		return $result
	End if
	ds.startTransaction()
	$inTransaction:=True
	$event:=ds.EnergyEvents.new()
	$event.vehicleID:=$vehicle.ID
	$event.recordedOn:=Current date
	$event.reading:=$reading
	$event.centiKWh:=$centiKWh
	$event.costPence:=$costPence
	$event.operationID:=$operationID
	$event.engineHours:=$vehicle.engineHours
	$event.hoursKnown:=True
	$status:=$event.save()
	If (Not($status.success))
		throw(1002; "Charging transaction save failed: "+String($status.statusText))
	End if
	$meter:=ds.MeterEvents.new()
	$meter.vehicleID:=$vehicle.ID
	$meter.odometer:=$reading
	$meter.engineHours:=$vehicle.engineHours
	$meter.previousOdometer:=$vehicle.odometer
	$meter.previousHours:=$vehicle.engineHours
	$meter.recordedBy:=Current system user
	$meter.recordedOn:=Current date
	$meter.source:="Charging"
	$meter.note:=$operationID
	$status:=$meter.save()
	If (Not($status.success))
		throw(1003; "Meter history save failed: "+String($status.statusText))
	End if
	$vehicle.odometer:=$reading
	$status:=$vehicle.save()
	If (Not($status.success))
		throw(1004; "Odometer save failed: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$vehicle.unlock()
		$result.message:="The charging transaction could not be committed."
		return $result
	End if
	$inTransaction:=False
	$vehicle.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Charging transaction recorded."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$vehicle.unlock()
	End if
	$result.message:="Charging transaction failed: "+String(Last errors[0].message)
End try

Function summary($vehicleID : Integer) -> $result : Object
var $events : cs.EnergyEventsSelection
var $i; $distance : Integer
var $cost : Real
$result:=New object("ok"; False; "message"; "At least two charging readings with increasing distance are required.")
$events:=ds.EnergyEvents.query("vehicleID = :1"; $vehicleID).orderBy("recordedOn, ID")
If ($events.length<2)
	return $result
End if
If (ds.MeterEvents.query("vehicleID = :1 and source = :2 and recordedOn >= :3 and recordedOn <= :4"; $vehicleID; "Correction"; $events[0].recordedOn; $events[$events.length-1].recordedOn).length>0)
	$result.message:="Cost per distance is unavailable across a meter correction."
	return $result
End if
$distance:=$events[$events.length-1].reading-$events[0].reading
If ($distance<=0)
	return $result
End if
For ($i; 1; $events.length-1)
	$cost:=$cost+$events[$i].costPence
End for
$result.ok:=True
$result.distanceKm:=$distance
$result.costPence:=$cost
$result.pencePerKm:=Round($cost/$distance; 2)

Function hourSummary($vehicleID : Integer) -> $result : Object
var $events : cs.EnergyEventsSelection
var $analysis : cs.EnergyAnalysis
$events:=ds.EnergyEvents.query("vehicleID = :1"; $vehicleID).orderBy("recordedOn, ID")
$analysis:=cs.EnergyAnalysis.new()
$result:=$analysis.hourSummary($vehicleID; $events.toCollection())
