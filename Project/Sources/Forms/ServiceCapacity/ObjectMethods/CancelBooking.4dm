var $service : cs.ScheduleService
var $result : Object
CONFIRM("Cancel this service booking and release its capacity?")
If (OK=0)
	return
End if
$service:=cs.ScheduleService.new()
$result:=$service.cancelService(Form.vehicleID)
Form.feedback:=$result.message
SERVICECAPACITY_Refresh
