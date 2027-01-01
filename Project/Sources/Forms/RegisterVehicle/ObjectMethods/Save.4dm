var $service : cs.FleetService
var $result : Object
$service:=cs.FleetService.new()
$result:=$service.register(Form.asset; Form.description; Form.department; Form.qualification; Form.usageClass; Form.energyType; Form.odometer; Form.engineHours)
Form.feedback:=$result.message
