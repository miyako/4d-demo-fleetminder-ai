var $service : cs.FleetService
var $result : Object
$service:=cs.FleetService.new()
$result:=$service.recordProfile(Form.vehicleID; Form.ownership; Form.specification; Form.warrantyUntil; Form.warrantyReference)
Form.feedback:=$result.message
