var $service : cs.MeterService
var $result : Object
$service:=cs.MeterService.new()
$result:=$service.correct(Form.vehicleID; Form.reading; Form.hours; Form.note)
Form.feedback:=$result.message
