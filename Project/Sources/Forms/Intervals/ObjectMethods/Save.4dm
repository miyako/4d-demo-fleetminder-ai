var $service : cs.MaintenanceService
var $result : Object
$service:=cs.MaintenanceService.new()
$result:=$service.setIntervals(Form.vehicleID; Form.days; Form.distance; Form.hours; Form.reason)
Form.feedback:=$result.message
