var $assignment : cs.AssignmentsEntity
var $search : cs.FleetSearch
var $result : Object
Case of
	: (FORM Event.code=On Load)
		$assignment:=ds.Assignments.get(Form.interruptedID)
		Form.routeTitle:=""
		Form.feedback:="Select a replacement vehicle, then choose a qualified driver."
		If ($assignment#Null)
			Form.routeTitle:=$assignment.route+" / "+$assignment.department+" / "+$assignment.shift
		Else
			Form.feedback:="Interrupted assignment not found."
		End if
		$search:=cs.FleetSearch.new()
		$result:=$search.filter(""; ""; "Available"; -1; -1)
		Form.vehicles:=$result.rows
End case
