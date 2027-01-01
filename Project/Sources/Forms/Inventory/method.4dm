Case of
	: (FORM Event.code=On Load)
		Form.rows:=INVENTORY_Rows()
		Form.quantity:=1
		Form.reference:=""
		Form.code:=""
		Form.description:=""
		Form.operationID:=Generate UUID
		Form.feedback:=""
End case
