Function completeTask($taskID : Integer; $outcome : Text) -> $result : Object
var $task : cs.JobTasksEntity
var $job : cs.JobsEntity
var $status : Object
var $user : Text
var $locked : Boolean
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
If ((Length(Trim($outcome))=0) | (Length($outcome)>255))
	$result.message:="Enter an outcome of up to 255 characters."
	return $result
End if
$user:=Current system user
If (Length(Trim($user))=0)
	$result.message:="The operating system user could not be identified."
	return $result
End if
Try
	$status:=$job.lock()
	If (Not($status.success))
		$result.message:="The job is being changed by another process."
		return $result
	End if
	$locked:=True
	$status:=$job.reload()
	If (Not($status.success))
		throw(1001; "Could not reload job: "+String($status.statusText))
	End if
	$status:=$task.reload()
	If (Not($status.success))
		throw(1002; "Could not reload task: "+String($status.statusText))
	End if
	If (($task.jobID#$job.ID) | ($job.state#"Open") | ($task.state#"Pending"))
		$result.message:="Only pending tasks on an open job can be completed."
		$job.unlock()
		return $result
	End if
	If ((ds.ServicePlans.query("jobID = :1 and state = :2"; $job.ID; "Planned").length>0) & (ds.ServicePlans.query("jobID = :1 and state = :2 and started = :3"; $job.ID; "Planned"; True).length=0))
		$result.message:="Start the preventive service before completing its tasks."
		$job.unlock()
		return $result
	End if
	$task.state:="Completed"
	$task.outcome:=Trim($outcome)
	$task.completedBy:=$user
	$task.completedOn:=Current date
	$status:=$task.save()
	If (Not($status.success))
		throw(1003; "Task could not be saved: "+String($status.statusText))
	End if
	$job.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Task outcome recorded. This does not release the vehicle."
Catch
	If ($locked)
		$job.unlock()
	End if
	$result.message:="Task completion failed: "+String(Last errors[0].message)
End try
