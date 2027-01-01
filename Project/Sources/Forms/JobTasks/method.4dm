Case of
	: (FORM Event.code=On Load)
		Form.tasks:=ds.JobTasks.query("jobID = :1"; Form.jobID).orderBy("ID").toCollection()
		Form.selected:=Null
		Form.outcome:=""
		Form.feedback:=""
End case
