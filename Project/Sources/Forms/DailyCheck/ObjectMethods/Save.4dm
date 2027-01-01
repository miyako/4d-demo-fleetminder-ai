var $service : cs.DailyCheckService
var $result : Object
If (Form.selectedDriver=Null)
	Form.feedback:="Select a driver."
	return
End if
$service:=cs.DailyCheckService.new()
$result:=$service.record(Form.vehicleID; Form.selectedDriver.ID; Form.outcome; Form.note; Form.attachmentRef; Form.reading; Form.hours)
Form.feedback:=$result.message
