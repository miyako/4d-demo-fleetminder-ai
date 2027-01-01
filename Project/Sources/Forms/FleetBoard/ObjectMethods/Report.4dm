var $result : Object
var $service : cs.DefectService
If (Form.selected=Null)
	Form.feedback:="Select a vehicle first."
Else
	$service:=cs.DefectService.new()
	$result:=$service.reportCritical(Form.selected.ID; Form.note; Form.reading)
	Form.feedback:=$result.message
	If ($result.ok)
		Form.vehicles:=ds.Vehicles.all().orderBy("assetCode")
		Form.note:=""
	End if
End if
