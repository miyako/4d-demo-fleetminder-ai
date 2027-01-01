If (FORM Event.code=On Load)
	FORM GOTO PAGE(1; *)
	Form.assignments:=ds.Assignments.query("state = :1"; "Interrupted").orderBy("assignedOn desc")
End if
