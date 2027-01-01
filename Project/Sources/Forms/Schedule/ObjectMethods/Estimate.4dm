var $service : cs.ScheduleService
var $result : Object
$service:=cs.ScheduleService.new()
$result:=$service.estimate(Form.jobID; Form.completionOn; Form.estimateReason)
Form.feedback:=$result.message
If ($result.ok)
	Form.estimateLabel:="Current estimate: "+String(Form.completionOn; "yyyy-MM-dd")+" / "+Trim(Form.estimateReason)
End if
