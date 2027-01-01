var $service : cs.FuelService
var $energy : cs.EnergyService
var $result : Object
If (Form.energyType="Electric")
	$energy:=cs.EnergyService.new()
	$result:=$energy.record(Form.vehicleID; Form.reading; Form.quantity; Form.cost; Form.operationID)
Else
	$service:=cs.FuelService.new()
	$result:=$service.record(Form.vehicleID; Form.reading; Form.quantity; Form.cost; Form.operationID)
End if
Form.feedback:=$result.message
If ($result.ok)
	Form.operationID:=Generate UUID
	FUEL_Refresh
End if
