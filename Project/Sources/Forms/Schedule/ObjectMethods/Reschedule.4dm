var $service : cs.ScheduleService
var $result : Object
If ((Form.bay=Null) | (Form.mechanic=Null))
	Form.feedback:="Select a bay and mechanic."
	return
End if
$service:=cs.ScheduleService.new()
$result:=$service.reschedule(Form.jobID; Form.bay.ID; Form.mechanic.ID; Form.plannedDate)
Form.feedback:=$result.message
If ($result.ok)
	Form.bookings:=ds.Bookings.query("state = :1"; "Booked").orderBy("plannedDate")
End if
