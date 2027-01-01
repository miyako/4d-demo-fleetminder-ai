If (FORM Event.code=On Load)
	Form.bays:=ds.Bays.all().orderBy("name").toCollection()
	Form.mechanics:=ds.Mechanics.all().orderBy("name").toCollection()
	Form.bay:=Null
	Form.mechanic:=Null
	Form.feedback:=""
	SERVICECAPACITY_Refresh
End if
