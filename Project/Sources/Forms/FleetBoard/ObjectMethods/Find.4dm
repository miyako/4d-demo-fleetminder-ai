var $search : cs.FleetSearch
$search:=cs.FleetSearch.new()
Form.vehicles:=$search.boardRows(Form.search)
Form.feedback:=String(Form.vehicles.length)+" matching vehicles."
