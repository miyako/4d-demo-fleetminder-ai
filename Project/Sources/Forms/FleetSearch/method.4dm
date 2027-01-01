var $service : cs.FleetSearch
var $result : Object
Case of
	: (FORM Event.code=On Load)
		Form.term:=""
		Form.department:=""
		Form.state:=""
		Form.minimum:=-1
		Form.maximum:=-1
		$service:=cs.FleetSearch.new()
		$result:=$service.filter(Form.term; Form.department; Form.state; Form.minimum; Form.maximum)
		Form.rows:=$result.rows
		Form.feedback:=$result.message
End case
