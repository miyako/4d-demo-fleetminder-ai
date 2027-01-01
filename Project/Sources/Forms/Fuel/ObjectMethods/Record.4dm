var $service : cs.FuelService
var $result : Object
$service:=cs.FuelService.new()
$result:=$service.record(Form.vehicleID; Form.reading; Form.quantity; Form.cost; Form.operationID)
Form.feedback:=$result.message
If ($result.ok)
	FUEL_Refresh
End if
