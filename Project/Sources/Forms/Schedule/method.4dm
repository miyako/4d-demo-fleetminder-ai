var $estimates : cs.JobEstimatesSelection
Case of
	: (FORM Event.code=On Load)
		Form.bays:=ds.Bays.all().orderBy("name").toCollection()
		Form.mechanics:=ds.Mechanics.all().orderBy("name").toCollection()
		Form.bookings:=ds.Bookings.query("state = :1"; "Booked").orderBy("plannedDate")
		Form.bay:=Null
		Form.mechanic:=Null
		Form.plannedDate:=Current date
		Form.completionOn:=Current date
		Form.estimateReason:=""
		$estimates:=ds.JobEstimates.query("jobID = :1"; Form.jobID).orderBy("ID desc")
		Form.estimateLabel:="No completion estimate recorded."
		If ($estimates.length>0)
			Form.completionOn:=$estimates[0].completionOn
			Form.estimateLabel:="Current estimate: "+String($estimates[0].completionOn; "yyyy-MM-dd")+" / "+$estimates[0].reason
		End if
		Form.feedback:=""
End case
