Function reportCritical($vehicleID : Integer; $description : Text; $reading : Integer) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $defect : cs.DefectsEntity
var $meter : cs.MeterEventsEntity
var $job : cs.JobsEntity
var $assignment : cs.AssignmentsEntity
var $assignments : cs.AssignmentsSelection
var $driver : cs.DriversEntity
var $task : cs.JobTasksEntity
var $taskNames : Collection
var $status : Object
var $i : Integer
$result:=New object("ok"; False; "message"; "The defect was not recorded.")
$vehicle:=ds.Vehicles.get($vehicleID)
If ($vehicle=Null)
	$result.message:="Select a vehicle."
	return $result
End if
If (Length(Trim($description))=0)
	$result.message:="Describe the defect."
	return $result
End if
If ($reading<$vehicle.odometer)
	$result.message:="The reading cannot be lower than the last recorded odometer."
	return $result
End if
If ($vehicle.status="Safety hold")
	$result.message:="This vehicle already has a safety hold; review its existing defects."
	return $result
End if
Try
	ds.startTransaction()
	$defect:=ds.Defects.new()
	$defect.vehicleID:=$vehicle.ID
	$defect.description:=$description
	$defect.severity:="Critical"
	$defect.state:="Open"
	$defect.reportedOn:=Current date
	$defect.reading:=$reading
	$status:=$defect.save()
	If (Not($status.success))
		throw(1001; "Defect save failed: "+String($status.statusText))
	End if
	$meter:=ds.MeterEvents.new()
	$meter.vehicleID:=$vehicle.ID
	$meter.odometer:=$reading
	$meter.engineHours:=$vehicle.engineHours
	$meter.recordedOn:=Current date
	$meter.source:="Defect"
	$meter.note:="Defect "+String($defect.ID)
	$status:=$meter.save()
	If (Not($status.success))
		throw(1008; "Meter history save failed: "+String($status.statusText))
	End if
	$job:=ds.Jobs.new()
	$job.vehicleID:=$vehicle.ID
	$job.defectID:=$defect.ID
	$job.state:="Open"
	$job.openedOn:=Current date
	$job.requiredSkill:="Safety"
	$status:=$job.save()
	If (Not($status.success))
		throw(1002; "Job save failed: "+String($status.statusText))
	End if
	$taskNames:=New collection("Repair reported defect"; "Inspect affected system"; "Complete roadworthiness check")
	For ($i; 0; $taskNames.length-1)
		$task:=ds.JobTasks.new()
		$task.jobID:=$job.ID
		$task.description:=$taskNames[$i]
		$task.state:="Pending"
		$task.outcome:=""
		$task.completedBy:=""
		$status:=$task.save()
		If (Not($status.success))
			throw(1007; "Required task save failed: "+String($status.statusText))
		End if
	End for
	$assignments:=ds.Assignments.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Active")
	For ($i; 0; $assignments.length-1)
		$assignment:=$assignments[$i]
		$assignment.state:="Interrupted"
		$status:=$assignment.save()
		If (Not($status.success))
			throw(1004; "Assignment interruption failed: "+String($status.statusText))
		End if
		$driver:=ds.Drivers.get($assignment.driverID)
		If ($driver=Null)
			throw(1005; "Assigned driver is missing.")
		End if
		$driver.status:="Available"
		$status:=$driver.save()
		If (Not($status.success))
			throw(1006; "Driver update failed: "+String($status.statusText))
		End if
	End for
	$vehicle.status:="Safety hold"
	$vehicle.odometer:=$reading
	$status:=$vehicle.save()
	If (Not($status.success))
		throw(1003; "Vehicle save failed: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$result.message:="The transaction could not be committed."
		return $result
	End if
	$result.ok:=True
	$result.message:="Safety hold applied and workshop job created."
Catch
	ds.cancelTransaction()
	$result.message:="Could not record defect: "+String(Last errors[0].message)
End try
