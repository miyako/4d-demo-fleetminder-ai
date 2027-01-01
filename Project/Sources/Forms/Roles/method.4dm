Case of
	: (FORM Event.code=On Load)
		Form.rows:=ds.UserRoles.all().orderBy("systemUser")
		Form.user:=""
		Form.role:="Mechanic"
		Form.reason:=""
		Form.feedback:=""
End case
