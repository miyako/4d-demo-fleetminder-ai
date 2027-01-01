var $service : cs.FuelService
var $summary : Object
Form.events:=ds.FuelEvents.query("vehicleID = :1"; Form.vehicleID).orderBy("recordedOn desc, ID desc").toCollection()
$service:=cs.FuelService.new()
$summary:=$service.summary(Form.vehicleID)
If ($summary.ok)
	Form.summary:=String($summary.pencePerKm)+" pence per km across "+String($summary.distanceKm)+" km."
Else
	Form.summary:=$summary.message
End if
