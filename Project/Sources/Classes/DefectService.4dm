Function reportCritical($vehicleID : Integer; $description : Text; $reading : Integer) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $status : Object
$result:=New object("ok"; False; "message"; "The defect was not recorded.")
$vehicle:=ds.Vehicles.get($vehicleID)
If ($vehicle=Null)
	$result.message:="Select a vehicle."
	return $result
End if
Try
	$status:=$vehicle.lock()
	If (Not($status.success))
		$result.message:="The vehicle is being changed by another process."
		return $result
	End if
	$status:=$vehicle.reload()
	If (Not($status.success))
		throw(1009; "Could not reload vehicle: "+String($status.statusText))
	End if
	$result:=This.reportLocked($vehicle; $description; $reading; $vehicle.engineHours; False)
	$vehicle.unlock()
Catch
	$vehicle.unlock()
	$result.message:="Could not record defect: "+String(Last errors[0].message)
End try

Function resolveMinor($defectID : Integer; $note : Text) -> $result : Object
var $defect : cs.DefectsEntity
var $vehicle : cs.VehiclesEntity
var $status : Object
var $user : Text
var $locked : Boolean
$result:=New object("ok"; False; "message"; "Concern was not resolved.")
$user:=Current system user
$note:=Trim($note)
If ((Length(Trim($user))=0) | (ds.UserRoles.query("systemUser = :1 and role = :2"; $user; "Supervisor").length#1))
	$result.message:="The current operating system user is not a demo supervisor."
	return $result
End if
If ((Length($note)=0) | (Length($note)>255))
	$result.message:="Enter a resolution note."
	return $result
End if
$defect:=ds.Defects.get($defectID)
If ($defect=Null)
	$result.message:="Select a concern."
	return $result
End if
$vehicle:=ds.Vehicles.get($defect.vehicleID)
If ($vehicle=Null)
	$result.message:="The vehicle no longer exists."
	return $result
End if
Try
	$status:=$vehicle.lock()
	If (Not($status.success))
		$result.message:="The vehicle is being changed by another process."
		return $result
	End if
	$locked:=True
	$status:=$defect.reload()
	If (Not($status.success))
		throw(1011; "Could not reload concern: "+String($status.statusText))
	End if
	If (($defect.vehicleID#$vehicle.ID) | ($defect.severity#"Minor") | ($defect.state#"Open"))
		$vehicle.unlock()
		$result.message:="Only open minor concerns can be resolved here."
		return $result
	End if
	$defect.state:="Resolved"
	$defect.resolution:=$note
	$defect.resolvedBy:=$user
	$defect.resolvedOn:=Current date
	$status:=$defect.save()
	If (Not($status.success))
		throw(1012; "Could not save resolution: "+String($status.statusText))
	End if
	$vehicle.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Concern resolved."
Catch
	If ($locked)
		$vehicle.unlock()
	End if
	$result.message:="Could not resolve concern: "+String(Last errors[0].message)
End try

Function reportLocked($vehicle : cs.VehiclesEntity; $description : Text; $reading : Integer; $hours : Integer; $deferDriverUnlock : Boolean) -> $result : Object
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
var $driverLocked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "The defect was not recorded.")
If ($vehicle=Null)
	$result.message:="Select a vehicle."
	return $result
End if
If (Length(Trim($description))=0)
	$result.message:="Describe the defect."
	return $result
End if
If (($reading<$vehicle.odometer) | ($hours<$vehicle.engineHours))
	$result.message:="Meter readings cannot be lower than the last recorded values."
	return $result
End if
If (ds.Defects.query("vehicleID = :1 and severity = :2 and state = :3 and description = :4"; $vehicle.ID; "Critical"; "Open"; $description).length>0)
	$result.message:="An open critical defect with this description is already recorded."
	return $result
End if
Try
	$assignments:=ds.Assignments.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Active")
	If ($assignments.length>1)
		$result.message:="The vehicle has inconsistent active assignments; resolve this before reporting."
		return $result
	End if
	If ($assignments.length=1)
		$assignment:=$assignments[0]
		$driver:=ds.Drivers.get($assignment.driverID)
		If ($driver=Null)
			throw(1005; "Assigned driver is missing.")
		End if
		$status:=$driver.lock()
		If (Not($status.success))
			$result.message:="The assigned driver is being changed by another process."
			return $result
		End if
		$driverLocked:=True
		$status:=$driver.reload()
		If (Not($status.success))
			throw(1010; "Could not reload assigned driver: "+String($status.statusText))
		End if
	End if
	ds.startTransaction()
	$inTransaction:=True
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
	$meter.engineHours:=$hours
	$meter.previousOdometer:=$vehicle.odometer
	$meter.previousHours:=$vehicle.engineHours
	$meter.recordedBy:=Current system user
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
	For ($i; 0; $assignments.length-1)
		$assignment:=$assignments[$i]
		$assignment.state:="Interrupted"
		$status:=$assignment.save()
		If (Not($status.success))
			throw(1004; "Assignment interruption failed: "+String($status.statusText))
		End if
		$driver.status:="Available"
		$status:=$driver.save()
		If (Not($status.success))
			throw(1006; "Driver update failed: "+String($status.statusText))
		End if
	End for
	$vehicle.status:="Safety hold"
	$vehicle.odometer:=$reading
	$vehicle.engineHours:=$hours
	$status:=$vehicle.save()
	If (Not($status.success))
		throw(1003; "Vehicle save failed: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		If ($driverLocked)
			$driver.unlock()
		End if
		$result.message:="The transaction could not be committed."
		return $result
	End if
	$inTransaction:=False
	If ($driverLocked)
		If ($deferDriverUnlock)
			$result.lockedDriver:=$driver
		Else
			$driver.unlock()
		End if
		$driverLocked:=False
	End if
	$result.ok:=True
	$result.message:="Safety hold applied and workshop job created."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($driverLocked)
		$driver.unlock()
	End if
	$result.message:="Could not record defect: "+String(Last errors[0].message)
End try
