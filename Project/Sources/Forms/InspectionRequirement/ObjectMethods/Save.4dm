var $service : cs.InspectionService
var $result : Object
$service:=cs.InspectionService.new()
$result:=$service.setRequirement(Form.vehicleID; Form.kind; Form.dueOn; Form.reason)
Form.feedback:=$result.message
