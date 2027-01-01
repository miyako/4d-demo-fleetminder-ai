Function record($vehicleID : Integer; $reading : Integer; $centilitres : Integer; $costPence : Integer; $operationID : Text) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $event : cs.FuelEventsEntity
var $meter : cs.MeterEventsEntity
var $existing : cs.FuelEventsSelection
var $status : Object
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Fuel transaction was not recorded.")
If (($centilitres<=0) | ($centilitres>1000000) | ($costPence<=0) | ($costPence>100000000) | (Length(Trim($operationID))=0) | (Length($operationID)>60))
	$result.message:="Enter positive fuel quantity and cost, and a valid operation ID."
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
	$existing:=ds.FuelEvents.query("operationID = :1"; $operationID)
	If ($existing.length>0)
		$event:=$existing[0]
		If (($event.vehicleID=$vehicleID) & ($event.reading=$reading) & ($event.centilitres=$centilitres) & ($event.costPence=$costPence))
			$result.ok:=True
			$result.message:="This fuel transaction was already recorded."
		Else
			$result.message:="The operation ID has already been used for another request."
		End if
		$vehicle.unlock()
		return $result
	End if
	If (($vehicle.energyType#"Diesel") & ($vehicle.energyType#"Petrol"))
		$result.message:="Fuel transactions require a petrol or diesel vehicle."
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
	$event:=ds.FuelEvents.new()
	$event.vehicleID:=$vehicle.ID
	$event.recordedOn:=Current date
	$event.reading:=$reading
	$event.centilitres:=$centilitres
	$event.costPence:=$costPence
	$event.operationID:=$operationID
	$event.fuelType:=$vehicle.energyType
	$event.engineHours:=$vehicle.engineHours
	$event.hoursKnown:=True
	$status:=$event.save()
	If (Not($status.success))
		throw(1002; "Fuel transaction save failed: "+String($status.statusText))
	End if
	$meter:=ds.MeterEvents.new()
	$meter.vehicleID:=$vehicle.ID
	$meter.odometer:=$reading
	$meter.engineHours:=$vehicle.engineHours
	$meter.previousOdometer:=$vehicle.odometer
	$meter.previousHours:=$vehicle.engineHours
	$meter.recordedBy:=Current system user
	$meter.recordedOn:=Current date
	$meter.source:="Fuel"
	$meter.note:=$operationID
	$status:=$meter.save()
	If (Not($status.success))
		throw(1004; "Meter history save failed: "+String($status.statusText))
	End if
	$vehicle.odometer:=$reading
	$status:=$vehicle.save()
	If (Not($status.success))
		throw(1003; "Odometer save failed: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$vehicle.unlock()
		$result.message:="The fuel transaction could not be committed."
		return $result
	End if
	$inTransaction:=False
	$vehicle.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Fuel transaction recorded."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$vehicle.unlock()
	End if
	$result.message:="Fuel transaction failed: "+String(Last errors[0].message)
End try

Function summary($vehicleID : Integer) -> $result : Object
var $events : cs.FuelEventsSelection
var $i; $distance : Integer
var $cost : Real
$result:=New object("ok"; False; "message"; "At least two fuel readings with increasing distance are required.")
$events:=ds.FuelEvents.query("vehicleID = :1"; $vehicleID).orderBy("recordedOn, ID")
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
var $events : cs.FuelEventsSelection
var $analysis : cs.EnergyAnalysis
$events:=ds.FuelEvents.query("vehicleID = :1"; $vehicleID).orderBy("recordedOn, ID")
$analysis:=cs.EnergyAnalysis.new()
$result:=$analysis.hourSummary($vehicleID; $events.toCollection())
