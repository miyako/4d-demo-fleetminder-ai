var $service : cs.MaintenanceService
var $result : Object
$service:=cs.MaintenanceService.new()
$result:=$service.recordVerified(Form.vehicleID; Form.serviceDate; Form.reading; Form.hours; Form.reference)
Form.feedback:=$result.message
