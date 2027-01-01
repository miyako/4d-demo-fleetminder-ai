Case of
	: (FORM Event.code=On Load)
		Form.bays:=ds.Bays.all().orderBy("name").toCollection()
		Form.mechanics:=ds.Mechanics.all().orderBy("name").toCollection()
		Form.bookings:=ds.Bookings.query("state = :1"; "Booked").orderBy("plannedDate")
		Form.bay:=Null
		Form.mechanic:=Null
		Form.plannedDate:=Current date
		Form.feedback:=""
End case
