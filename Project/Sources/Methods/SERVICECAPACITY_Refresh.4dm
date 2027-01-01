var $plans : cs.ServicePlansSelection
var $bookings : cs.BookingsSelection
Form.planLabel:="No active service plan."
Form.currentBooking:="No active service booking."
$plans:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; Form.vehicleID; "Planned")
If ($plans.length=1)
	Form.planLabel:="Plan "+String($plans[0].ID)+" / "+String($plans[0].plannedOn; "yyyy-MM-dd")+" / "+$plans[0].vehicle.assetCode
	$bookings:=ds.Bookings.query("servicePlanID = :1 and state = :2"; $plans[0].ID; "Booked")
	If ($bookings.length=1)
		Form.currentBooking:="Booked: "+$bookings[0].bay.name+" / "+$bookings[0].mechanic.name
	Else
		If ($bookings.length>1)
			Form.currentBooking:="Conflicting service bookings require investigation."
		End if
	End if
Else
	If ($plans.length>1)
		Form.planLabel:="Conflicting service plans require investigation."
	End if
End if
