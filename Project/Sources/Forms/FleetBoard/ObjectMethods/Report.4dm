var $result : Object
var $service : cs.DefectService
var $search : cs.FleetSearch
If (Form.selected=Null)
	Form.feedback:="Select a vehicle first."
Else
	$service:=cs.DefectService.new()
	$result:=$service.reportCritical(Form.selected.ID; Form.note; Form.reading)
	Form.feedback:=$result.message
	If ($result.ok)
		$search:=cs.FleetSearch.new()
		Form.vehicles:=$search.boardRows(Form.search)
		Form.note:=""
	End if
End if
