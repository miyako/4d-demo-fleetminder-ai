If (Form.selected#Null)
	Form.reading:=Form.selected.odometer
	If (Length(Form.selected.inspectionBlock)>0)
		Form.feedback:=Form.selected.inspectionBlock
	Else
		Form.feedback:="Select an action for this vehicle."
	End if
End if
