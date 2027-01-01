var $vehicle : cs.VehiclesEntity
var $service : cs.MaintenanceService
var $due : Object
If (FORM Event.code=On Load)
	$vehicle:=ds.Vehicles.get(Form.vehicleID)
	If ($vehicle=Null)
		Form.feedback:="Vehicle not found."
		return
	End if
	Form.vehicleTitle:=$vehicle.assetCode+" / "+$vehicle.description
	$service:=cs.MaintenanceService.new()
	$due:=$service.due($vehicle.ID; Current date)
	If ($due.ok)
		Form.dueLabel:="Due "+String($due.nextDate; "yyyy-MM-dd")+" / "+String($due.nextDistance)+" km / "+String($due.nextHours)+" hours"
	Else
		Form.dueLabel:=$due.message
	End if
	Form.plans:=ds.ServicePlans.query("vehicleID = :1"; $vehicle.ID).orderBy("ID desc")
	Form.plannedOn:=Current date
	Form.reason:=""
	Form.feedback:=""
End if
