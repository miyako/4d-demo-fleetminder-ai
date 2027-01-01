var $service : cs.MaintenanceService
var $result : Object
$service:=cs.MaintenanceService.new()
$result:=$service.cancelPlan(Form.vehicleID; Form.reason)
Form.feedback:=$result.message
If ($result.ok)
	Form.plans:=ds.ServicePlans.query("vehicleID = :1"; Form.vehicleID).orderBy("ID desc")
End if
