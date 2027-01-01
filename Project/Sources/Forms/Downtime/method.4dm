var $service : cs.DowntimeService
Case of
	: (FORM Event.code=On Load)
		$service:=cs.DowntimeService.new()
		Form.rows:=$service.rows(Current date)
End case
