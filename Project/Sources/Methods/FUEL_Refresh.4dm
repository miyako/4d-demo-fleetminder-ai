var $service : cs.FuelService
var $energy : cs.EnergyService
var $fuelEvents : cs.FuelEventsSelection
var $energyEvents : cs.EnergyEventsSelection
var $i : Integer
var $summary : Object
var $hourSummary : Object
var $costs : cs.CostService
var $costSummary : Object
Form.events:=New collection()
If (Form.energyType="Electric")
	$energyEvents:=ds.EnergyEvents.query("vehicleID = :1"; Form.vehicleID).orderBy("recordedOn desc, ID desc")
	For ($i; 0; $energyEvents.length-1)
		Form.events.push(New object("recordedOn"; $energyEvents[$i].recordedOn; "fuelType"; "Electric"; "reading"; $energyEvents[$i].reading; "quantity"; $energyEvents[$i].centiKWh; "costPence"; $energyEvents[$i].costPence))
	End for
	$energy:=cs.EnergyService.new()
	$summary:=$energy.summary(Form.vehicleID)
	$hourSummary:=$energy.hourSummary(Form.vehicleID)
Else
	$fuelEvents:=ds.FuelEvents.query("vehicleID = :1"; Form.vehicleID).orderBy("recordedOn desc, ID desc")
	For ($i; 0; $fuelEvents.length-1)
		Form.events.push(New object("recordedOn"; $fuelEvents[$i].recordedOn; "fuelType"; $fuelEvents[$i].fuelType; "reading"; $fuelEvents[$i].reading; "quantity"; $fuelEvents[$i].centilitres; "costPence"; $fuelEvents[$i].costPence))
	End for
	$service:=cs.FuelService.new()
	$summary:=$service.summary(Form.vehicleID)
	$hourSummary:=$service.hourSummary(Form.vehicleID)
End if
If ($hourSummary.ok)
	Form.hourSummary:=String($hourSummary.pencePerHour)+" pence per operating hour across "+String($hourSummary.operatingHours)+" hours."
Else
	Form.hourSummary:=$hourSummary.message
End if
If ($summary.ok)
	Form.summary:=String($summary.pencePerKm)+" pence per km across "+String($summary.distanceKm)+" km."
Else
	Form.summary:=$summary.message
End if
$costs:=cs.CostService.new()
$costSummary:=$costs.summary(Form.vehicleID)
If ($costSummary.ok)
	Form.workCostSummary:="Recorded pence: energy "+String($costSummary.energyPence)+" / work "+String($costSummary.workPence)+" / parts "+String($costSummary.partsPence)+" / total "+String($costSummary.totalPence)+"."
Else
	Form.workCostSummary:=$costSummary.message
End if
