var $service : cs.MaintenanceService
var $result : Object
$service:=cs.MaintenanceService.new()
$result:=$service.startService(Form.vehicleID)
Form.feedback:=$result.message
If ($result.ok)
	Form.plans:=ds.ServicePlans.query("vehicleID = :1"; Form.vehicleID).orderBy("ID desc")
End if
