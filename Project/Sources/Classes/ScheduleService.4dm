Function book($jobID : Integer; $bayID : Integer; $mechanicID : Integer; $date : Date) -> $result : Object
var $job : cs.JobsEntity
var $bay : cs.BaysEntity
var $mechanic : cs.MechanicsEntity
var $booking : cs.BookingsEntity
var $existing : cs.BookingsSelection
var $status : Object
var $history : Object
var $bayKey; $mechanicKey : Text
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Workshop booking was not made.")
If ($date<Current date)
	$result.message:="Choose today or a future date."
	return $result
End if
$job:=ds.Jobs.get($jobID)
$bay:=ds.Bays.get($bayID)
$mechanic:=ds.Mechanics.get($mechanicID)
If (($job=Null) | ($bay=Null) | ($mechanic=Null))
	$result.message:="Select a job, bay and mechanic."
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
	$existing:=ds.Bookings.query("jobID = :1"; $jobID)
	If ($existing.length>0)
		$booking:=$existing[0]
		If ($booking.state#"Cancelled")
			If (($booking.state="Booked") & ($booking.bayID=$bayID) & ($booking.mechanicID=$mechanicID) & ($booking.plannedDate=$date))
				$result.ok:=True
				$result.message:="This booking was already recorded."
			Else
				$result.message:="This job already has a booking; use reschedule."
			End if
			$job.unlock()
			return $result
		End if
	End if
	If ($job.state#"Open")
		$result.message:="Only open jobs can be booked."
		$job.unlock()
		return $result
	End if
	If (($job.requiredSkill="") | ($mechanic.skill#$job.requiredSkill))
		$result.message:="The selected mechanic does not have the required skill."
		$job.unlock()
		return $result
	End if
	$bayKey:=String($date; "yyyy-MM-dd")+"/bay/"+String($bayID)
	$mechanicKey:=String($date; "yyyy-MM-dd")+"/mechanic/"+String($mechanicID)
	If (ds.Bookings.query("bayKey = :1"; $bayKey).length>0)
		$result.message:="That bay is already booked for this date."
		$job.unlock()
		return $result
	End if
	If (ds.Bookings.query("mechanicKey = :1"; $mechanicKey).length>0)
		$result.message:="That mechanic is already booked for this date."
		$job.unlock()
		return $result
	End if
	ds.startTransaction()
	$inTransaction:=True
	If ($booking=Null)
		$booking:=ds.Bookings.new()
	End if
	$booking.jobID:=$job.ID
	$booking.bayID:=$bay.ID
	$booking.mechanicID:=$mechanic.ID
	$booking.plannedDate:=$date
	$booking.state:="Booked"
	$booking.bayKey:=$bayKey
	$booking.mechanicKey:=$mechanicKey
	$status:=$booking.save()
	If (Not($status.success))
		throw(1002; "The booking could not be saved: "+String($status.statusText))
	End if
	$history:=This.saveEvent($booking; "Booked"; 0; 0; !00-00-00!)
	If (Not($history.success))
		throw(1003; "Could not save booking history: "+String($history.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$job.unlock()
		$result.message:="The booking could not be committed."
		return $result
	End if
	$inTransaction:=False
	$job.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Workshop capacity booked for "+String($date; "yyyy-MM-dd")+"."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$job.unlock()
	End if
	$result.message:="Workshop booking failed: "+String(Last errors[0].message)
End try

Function cancel($jobID : Integer) -> $result : Object
var $job : cs.JobsEntity
var $booking : cs.BookingsEntity
var $bookings : cs.BookingsSelection
var $status : Object
var $oldBay; $oldMechanic : Integer
var $oldDate : Date
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Booking was not cancelled.")
$job:=ds.Jobs.get($jobID)
If ($job=Null)
	$result.message:="Select a workshop job."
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
	$bookings:=ds.Bookings.query("jobID = :1 and state = :2"; $jobID; "Booked")
	If (($job.state#"Open") | ($bookings.length#1))
		$job.unlock()
		$result.message:="Select an open job with one active booking."
		return $result
	End if
	$booking:=$bookings[0]
	$oldBay:=$booking.bayID
	$oldMechanic:=$booking.mechanicID
	$oldDate:=$booking.plannedDate
	ds.startTransaction()
	$inTransaction:=True
	$booking.state:="Cancelled"
	$booking.bayKey:="cancelled/bay/"+String($booking.ID)
	$booking.mechanicKey:="cancelled/mechanic/"+String($booking.ID)
	$status:=$booking.save()
	If (Not($status.success))
		throw(1002; "Could not cancel booking: "+String($status.statusText))
	End if
	$status:=This.saveEvent($booking; "Cancelled"; $oldBay; $oldMechanic; $oldDate)
	If (Not($status.success))
		throw(1003; "Could not save booking history: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$job.unlock()
		$result.message:="Cancellation could not be committed."
		return $result
	End if
	$inTransaction:=False
	$job.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Booking cancelled; capacity is available."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$job.unlock()
	End if
	$result.message:="Cancellation failed: "+String(Last errors[0].message)
End try

Function reschedule($jobID : Integer; $bayID : Integer; $mechanicID : Integer; $date : Date) -> $result : Object
var $job : cs.JobsEntity
var $bay : cs.BaysEntity
var $mechanic : cs.MechanicsEntity
var $booking : cs.BookingsEntity
var $bookings; $collisions : cs.BookingsSelection
var $status : Object
var $bayKey; $mechanicKey : Text
var $oldBay; $oldMechanic : Integer
var $oldDate : Date
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Booking was not rescheduled.")
If ($date<Current date)
	$result.message:="Choose today or a future date."
	return $result
End if
$job:=ds.Jobs.get($jobID)
$bay:=ds.Bays.get($bayID)
$mechanic:=ds.Mechanics.get($mechanicID)
If (($job=Null) | ($bay=Null) | ($mechanic=Null))
	$result.message:="Select a job, bay and mechanic."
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
	$bookings:=ds.Bookings.query("jobID = :1 and state = :2"; $jobID; "Booked")
	If (($job.state#"Open") | ($bookings.length#1))
		$job.unlock()
		$result.message:="Select an open job with one active booking."
		return $result
	End if
	If (($job.requiredSkill="") | ($mechanic.skill#$job.requiredSkill))
		$job.unlock()
		$result.message:="The selected mechanic does not have the required skill."
		return $result
	End if
	$booking:=$bookings[0]
	$bayKey:=String($date; "yyyy-MM-dd")+"/bay/"+String($bayID)
	$mechanicKey:=String($date; "yyyy-MM-dd")+"/mechanic/"+String($mechanicID)
	$collisions:=ds.Bookings.query("bayKey = :1 and ID # :2"; $bayKey; $booking.ID)
	If ($collisions.length>0)
		$job.unlock()
		$result.message:="That bay is already booked for this date."
		return $result
	End if
	$collisions:=ds.Bookings.query("mechanicKey = :1 and ID # :2"; $mechanicKey; $booking.ID)
	If ($collisions.length>0)
		$job.unlock()
		$result.message:="That mechanic is already booked for this date."
		return $result
	End if
	If (($booking.bayID=$bayID) & ($booking.mechanicID=$mechanicID) & ($booking.plannedDate=$date))
		$job.unlock()
		$result.ok:=True
		$result.message:="The booking already has those resources."
		return $result
	End if
	$oldBay:=$booking.bayID
	$oldMechanic:=$booking.mechanicID
	$oldDate:=$booking.plannedDate
	ds.startTransaction()
	$inTransaction:=True
	$booking.bayID:=$bayID
	$booking.mechanicID:=$mechanicID
	$booking.plannedDate:=$date
	$booking.bayKey:=$bayKey
	$booking.mechanicKey:=$mechanicKey
	$status:=$booking.save()
	If (Not($status.success))
		throw(1002; "Could not reschedule booking: "+String($status.statusText))
	End if
	$status:=This.saveEvent($booking; "Rescheduled"; $oldBay; $oldMechanic; $oldDate)
	If (Not($status.success))
		throw(1003; "Could not save booking history: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$job.unlock()
		$result.message:="Rescheduling could not be committed."
		return $result
	End if
	$inTransaction:=False
	$job.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Booking rescheduled."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$job.unlock()
	End if
	$result.message:="Rescheduling failed: "+String(Last errors[0].message)
End try

Function saveEvent($booking : cs.BookingsEntity; $kind : Text; $oldBay : Integer; $oldMechanic : Integer; $oldDate : Date) -> $status : Object
var $event : cs.BookingEventsEntity
$event:=ds.BookingEvents.new()
$event.bookingID:=$booking.ID
$event.kind:=$kind
$event.oldBayID:=$oldBay
$event.oldMechanicID:=$oldMechanic
$event.oldDate:=$oldDate
If ($booking.state="Booked")
	$event.newBayID:=$booking.bayID
	$event.newMechanicID:=$booking.mechanicID
	$event.newDate:=$booking.plannedDate
Else
	$event.newBayID:=0
	$event.newMechanicID:=0
	$event.newDate:=!00-00-00!
End if
$event.recordedOn:=Current date
$event.recordedBy:=Current system user
$status:=$event.save()

Function estimate($jobID : Integer; $completionOn : Date; $reason : Text) -> $result : Object
var $job : cs.JobsEntity
var $estimate : cs.JobEstimatesEntity
var $previous : cs.JobEstimatesSelection
var $status : Object
var $actor : Text
var $locked : Boolean
$result:=New object("ok"; False; "message"; "Completion estimate was not recorded.")
$actor:=Trim(Current system user)
$reason:=Trim($reason)
If (($completionOn=!00-00-00!) | ($completionOn<Current date) | (Length($reason)=0) | (Length($reason)>200) | (Length($actor)=0) | (Length($actor)>120))
	$result.message:="Enter today or a future completion date and a reason."
	return $result
End if
$job:=ds.Jobs.get($jobID)
If ($job=Null)
	$result.message:="Select a workshop job."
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
	If ($job.state#"Open")
		$job.unlock()
		$result.message:="Only open jobs can be estimated."
		return $result
	End if
	$previous:=ds.JobEstimates.query("jobID = :1"; $jobID).orderBy("ID desc")
	If ($previous.length>0)
		If (($previous[0].completionOn=$completionOn) & ($previous[0].reason=$reason) & ($previous[0].recordedBy=$actor))
			$job.unlock()
			$result.ok:=True
			$result.message:="This estimate was already recorded."
			return $result
		End if
	End if
	$estimate:=ds.JobEstimates.new()
	$estimate.jobID:=$jobID
	$estimate.completionOn:=$completionOn
	$estimate.reason:=$reason
	$estimate.recordedBy:=$actor
	$estimate.recordedOn:=Current date
	$status:=$estimate.save()
	If (Not($status.success))
		throw(1002; "Could not save estimate: "+String($status.statusText))
	End if
	$job.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Completion estimate recorded; this is not a release authorisation."
Catch
	If ($locked)
		$job.unlock()
	End if
	$result.message:="Completion estimate failed: "+String(Last errors[0].message)
End try
