Function completeTask($taskID : Integer; $outcome : Text) -> $result : Object
var $task : cs.JobTasksEntity
var $job : cs.JobsEntity
var $status : Object
var $user : Text
$result:=New object("ok"; False; "message"; "Task was not completed.")
$task:=ds.JobTasks.get($taskID)
If ($task=Null)
	$result.message:="Select a task."
	return $result
End if
$job:=ds.Jobs.get($task.jobID)
If ($job=Null)
	$result.message:="The task's workshop job no longer exists."
	return $result
End if
If (($job.state#"Open") | ($task.state#"Pending"))
	$result.message:="Only pending tasks on an open job can be completed."
	return $result
End if
If ((Length(Trim($outcome))=0) | (Length($outcome)>255))
	$result.message:="Enter an outcome of up to 255 characters."
	return $result
End if
$user:=Current system user
If (Length(Trim($user))=0)
	$result.message:="The operating system user could not be identified."
	return $result
End if
$task.state:="Completed"
$task.outcome:=Trim($outcome)
$task.completedBy:=$user
$task.completedOn:=Current date
$status:=$task.save()
If (Not($status.success))
	$result.message:="Task could not be saved: "+String($status.statusText)
	return $result
End if
$result.ok:=True
$result.message:="Task outcome recorded. This does not release the vehicle."
