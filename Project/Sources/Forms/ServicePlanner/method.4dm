If (FORM Event.code=On Load)
	FORM GOTO PAGE(1; *)
	Form.rows:=PLANNER_Rows()
End if
