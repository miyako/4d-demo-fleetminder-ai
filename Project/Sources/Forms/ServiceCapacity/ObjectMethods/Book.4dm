var $service : cs.ScheduleService
var $result : Object
If ((Form.bay=Null) | (Form.mechanic=Null))
	Form.feedback:="Select a bay and mechanic."
	return
End if
$service:=cs.ScheduleService.new()
$result:=$service.bookService(Form.vehicleID; Form.bay.ID; Form.mechanic.ID)
Form.feedback:=$result.message
SERVICECAPACITY_Refresh
