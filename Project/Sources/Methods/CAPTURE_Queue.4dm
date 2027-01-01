//%attributes = {"invisible":true}
If (Form.captureHop=Null)
	Form.captureHop:=1
	CALL FORM(Current form window; Formula(CAPTURE_Queue))
	return
End if
CALL FORM(Current form window; Formula(CAPTURE_Save))
