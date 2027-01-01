var $service : cs.MaintenanceService
var $result : Object
CONFIRM("Cancel this service plan and release any booked capacity?")
If (OK=0)
	return
End if
$service:=cs.MaintenanceService.new()
$result:=$service.cancelPlan(Form.vehicleID; Form.reason)
Form.feedback:=$result.message
If ($result.ok)
	Form.plans:=ds.ServicePlans.query("vehicleID = :1"; Form.vehicleID).orderBy("ID desc")
End if
