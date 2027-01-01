MESSAGES OFF
var $job : cs.JobsEntity
var $result : Object
$job:=ds.Jobs.all()[0]
$result:=DOC_WorkOrder($job.ID; "/PACKAGE/docs/sample-work-order.pdf")
File("/PACKAGE/document-report.json").setText(JSON Stringify($result; *))
QUIT 4D
