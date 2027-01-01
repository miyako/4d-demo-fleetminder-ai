Function release($jobID : Integer; $note : Text) -> $result : Object
var $user : Text
var $job : cs.JobsEntity
var $vehicle : cs.VehiclesEntity
var $defect : cs.DefectsEntity
var $event : cs.ReleaseEventsEntity
var $bookings : cs.BookingsSelection
var $booking : cs.BookingsEntity
var $status : Object
var $inspections : cs.InspectionService
var $block : Text
var $scheduler : cs.ScheduleService
var $otherJobs : cs.JobsSelection
var $otherJob : cs.JobsEntity
var $i : Integer
var $nextStatus : Text
var $vehicleLocked; $jobLocked; $inTransaction; $otherOpen : Boolean
$result:=New object("ok"; False; "message"; "Vehicle was not released.")
$user:=Current system user
If ((Length(Trim($user))=0) | (ds.UserRoles.query("systemUser = :1 and role = :2"; $user; "Supervisor").length#1))
	$result.message:="The current operating system user is not an authorised supervisor."
	return $result
End if
If ((Length(Trim($note))=0) | (Length($note)>255))
	$result.message:="Enter a sign-off note of up to 255 characters."
	return $result
End if
$job:=ds.Jobs.get($jobID)
If ($job=Null)
	$result.message:="Select a workshop job."
	return $result
End if
$vehicle:=ds.Vehicles.get($job.vehicleID)
If ($vehicle=Null)
	$result.message:="The job's vehicle no longer exists."
	return $result
End if
Try
	$status:=$vehicle.lock()
	If (Not($status.success))
		$result.message:="The vehicle is being changed by another process."
		return $result
	End if
	$vehicleLocked:=True
	$status:=$job.lock()
	If (Not($status.success))
		$vehicle.unlock()
		$result.message:="The job is being changed by another process."
		return $result
	End if
	$jobLocked:=True
	$status:=$vehicle.reload()
	If (Not($status.success))
		throw(1001; "Could not reload vehicle: "+String($status.statusText))
	End if
	$status:=$job.reload()
	If (Not($status.success))
		throw(1002; "Could not reload job: "+String($status.statusText))
	End if
	$defect:=ds.Defects.get($job.defectID)
	If (($job.state#"Open") | ($vehicle.status#"Safety hold") | ($defect=Null))
		$result.message:="This job is not an open safety-hold job."
		$job.unlock()
		$vehicle.unlock()
		return $result
	End if
	If (($defect.vehicleID#$vehicle.ID) | ($defect.state#"Open") | ($defect.severity#"Critical"))
		$result.message:="The linked critical defect is not open for this vehicle."
		$job.unlock()
		$vehicle.unlock()
		return $result
	End if
	If ((ds.JobTasks.query("jobID = :1"; $job.ID).length<3) | (ds.JobTasks.query("jobID = :1 and state # :2"; $job.ID; "Completed").length>0))
		$result.message:="All required workshop tasks and inspections must be completed."
		$job.unlock()
		$vehicle.unlock()
		return $result
	End if
	If (ds.Reservations.query("jobID = :1 and state = :2"; $job.ID; "Reserved").length>0)
		$result.message:="Issue or cancel all reserved parts before sign-off."
		$job.unlock()
		$vehicle.unlock()
		return $result
	End if
	If (ds.Jobs.query("defectID = :1 and state = :2"; $defect.ID; "Open").length#1)
		$result.message:="The defect has inconsistent open jobs."
		$job.unlock()
		$vehicle.unlock()
		return $result
	End if
	$otherOpen:=(ds.Defects.query("vehicleID = :1 and severity = :2 and state = :3 and ID # :4"; $vehicle.ID; "Critical"; "Open"; $defect.ID).length>0)
	$otherJobs:=ds.Jobs.query("vehicleID = :1 and state = :2 and ID # :3"; $vehicle.ID; "Open"; $job.ID)
	For ($i; 0; $otherJobs.length-1)
		$otherJob:=$otherJobs[$i]
		If (ds.ServicePlans.query("jobID = :1 and state = :2"; $otherJob.ID; "Planned").length#1)
			$otherOpen:=True
		End if
	End for
	$nextStatus:="Available"
	If ($otherOpen)
		$nextStatus:="Safety hold"
	Else
		If (ds.ServicePlans.query("vehicleID = :1 and state = :2 and started = :3"; $vehicle.ID; "Planned"; True).length>0)
			$nextStatus:="Workshop"
		End if
	End if
	$inspections:=cs.InspectionService.new()
	$block:=$inspections.blockingMessage($vehicle.ID)
	If (Length($block)>0)
		$result.message:=$block
		$job.unlock()
		$vehicle.unlock()
		return $result
	End if
	ds.startTransaction()
	$inTransaction:=True
	$bookings:=ds.Bookings.query("jobID = :1 and state = :2"; $job.ID; "Booked")
	If ($bookings.length>0)
		$booking:=$bookings[0]
		$booking.state:="Closed"
		$booking.bayKey:="closed/bay/"+String($booking.ID)
		$booking.mechanicKey:="closed/mechanic/"+String($booking.ID)
		$status:=$booking.save()
		If (Not($status.success))
			throw(1007; "Could not close the workshop booking: "+String($status.statusText))
		End if
		$scheduler:=cs.ScheduleService.new()
		$status:=$scheduler.saveEvent($booking; "Closed"; $booking.bayID; $booking.mechanicID; $booking.plannedDate)
		If (Not($status.success))
			throw(1008; "Could not save booking history: "+String($status.statusText))
		End if
	End if
	$defect.state:="Resolved"
	$defect.resolution:=Trim($note)
	$defect.resolvedBy:=$user
	$defect.resolvedOn:=Current date
	$status:=$defect.save()
	If (Not($status.success))
		throw(1003; "Could not resolve defect: "+String($status.statusText))
	End if
	$job.state:="Closed"
	$status:=$job.save()
	If (Not($status.success))
		throw(1004; "Could not close job: "+String($status.statusText))
	End if
	If ($vehicle.status#$nextStatus)
		$vehicle.status:=$nextStatus
		$status:=$vehicle.save()
		If (Not($status.success))
			throw(1005; "Could not update vehicle: "+String($status.statusText))
		End if
	End if
	$event:=ds.ReleaseEvents.new()
	$event.jobID:=$job.ID
	$event.authorizer:=$user
	$event.note:=Trim($note)
	$event.releasedOn:=Current date
	$status:=$event.save()
	If (Not($status.success))
		throw(1006; "Could not record sign-off: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$job.unlock()
		$vehicle.unlock()
		$result.message:="The release transaction could not be committed."
		return $result
	End if
	$inTransaction:=False
	$job.unlock()
	$jobLocked:=False
	$vehicle.unlock()
	$vehicleLocked:=False
	$result.ok:=True
	If ($nextStatus="Safety hold")
		$result.message:="Job signed off; the vehicle remains on safety hold for other open work."
	Else
		If ($nextStatus="Workshop")
			$result.message:="Job signed off; preventive service remains in progress."
		Else
			$result.message:="Sign-off recorded; the vehicle is available."
		End if
	End if
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($jobLocked)
		$job.unlock()
	End if
	If ($vehicleLocked)
		$vehicle.unlock()
	End if
	$result.message:="Release failed: "+String(Last errors[0].message)
End try
