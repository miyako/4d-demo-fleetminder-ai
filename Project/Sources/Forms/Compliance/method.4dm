var $service : cs.InspectionService
Case of
	: (FORM Event.code=On Load)
		$service:=cs.InspectionService.new()
		Form.rows:=$service.calendar()
End case
