var $search : cs.FleetSearch
Case of
	: (FORM Event.code=On Load)
		FORM GOTO PAGE(1; *)
		$search:=cs.FleetSearch.new()
		Form.vehicles:=$search.boardRows("")
		Form.note:=""
		Form.search:=""
		Form.reading:=0
		Form.feedback:="Select a vehicle to report a safety-critical defect."
End case
