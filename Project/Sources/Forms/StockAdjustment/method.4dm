var $part : cs.PartsEntity
Case of
	: (FORM Event.code=On Load)
		$part:=ds.Parts.get(Form.partID)
		Form.quantity:=0
		Form.reason:=""
		Form.operationID:=Generate UUID
		Form.feedback:=""
		If ($part#Null)
			Form.partTitle:=$part.partCode+" / "+$part.description
		Else
			Form.feedback:="Part not found."
		End if
End case
