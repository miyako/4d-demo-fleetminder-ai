Case of
	: (FORM Event.code=On Load)
		Form.rows:=ds.Defects.query("severity = :1 and state = :2"; "Minor"; "Open").orderBy("reportedOn")
		Form.note:=""
		Form.feedback:=""
End case
