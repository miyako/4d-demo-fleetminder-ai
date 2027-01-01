If (FORM Event.code=On Load)
	FORM GOTO PAGE(1; *)
	Form.parts:=ds.Parts.all().orderBy("partCode")
	Form.quantity:=1
	Form.unitPence:=0
	Form.operationID:=Generate UUID
	Form.feedback:="Select a part to see available stock."
End if
