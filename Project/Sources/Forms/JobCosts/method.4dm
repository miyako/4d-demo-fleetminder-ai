Case of
	: (FORM Event.code=On Load)
		Form.rows:=ds.JobCosts.query("jobID = :1"; Form.jobID).orderBy("ID desc")
		Form.category:="Labour"
		Form.description:=""
		Form.minutes:=0
		Form.ratePence:=0
		Form.amountPence:=0
		Form.operationID:=Generate UUID
		Form.feedback:=""
End case
