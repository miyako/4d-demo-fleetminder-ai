var $service : cs.InspectionService
var $result : Object
$service:=cs.InspectionService.new()
$result:=$service.record(Form.vehicleID; Form.kind; Form.inspectedOn; Form.nextDue; Form.outcome; Form.evidence)
Form.feedback:=$result.message
