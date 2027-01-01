Case of
	: (FORM Event.code=On Load)
		FORM GOTO PAGE(1; *)
		Form.vehicles:=ds.Vehicles.all().orderBy("assetCode")
		Form.note:=""
		Form.search:=""
		Form.reading:=0
		Form.feedback:="Select a vehicle to report a safety-critical defect."
End case
