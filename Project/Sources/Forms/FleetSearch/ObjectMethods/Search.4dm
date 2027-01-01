var $service : cs.FleetSearch
var $result : Object
$service:=cs.FleetSearch.new()
$result:=$service.filter(Form.term; Form.department; Form.state; Form.minimum; Form.maximum)
Form.feedback:=$result.message
If ($result.ok)
	Form.rows:=$result.rows
End if
