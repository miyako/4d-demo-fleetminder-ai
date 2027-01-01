Case of
	: (FORM Event.code=On Load)
		Form.assignments:=ds.Assignments.query("state = :1"; "Active").orderBy("assignedOn desc")
		Form.selected:=Null
		Form.feedback:=""
End case
