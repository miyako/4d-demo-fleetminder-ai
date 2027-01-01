var $service : cs.ScheduleService
var $result : Object
CONFIRM("Cancel this job's workshop booking?")
If (OK=0)
	return
End if
$service:=cs.ScheduleService.new()
$result:=$service.cancel(Form.jobID)
Form.feedback:=$result.message
If ($result.ok)
	Form.bookings:=ds.Bookings.query("state = :1"; "Booked").orderBy("plannedDate")
End if
