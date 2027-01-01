If (FORM Event.code=On Load)
	FORM GOTO PAGE(1; *)
	Form.assignments:=INTERRUPT_Rows()
End if
