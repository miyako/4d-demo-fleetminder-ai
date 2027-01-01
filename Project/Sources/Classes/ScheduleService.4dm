Function book($jobID : Integer; $bayID : Integer; $mechanicID : Integer; $date : Date) -> $result : Object
var $job : cs.JobsEntity
var $bay : cs.BaysEntity
var $mechanic : cs.MechanicsEntity
var $booking : cs.BookingsEntity
var $existing : cs.BookingsSelection
var $status : Object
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
		If (($booking.state="Booked") & ($booking.bayID=$bayID) & ($booking.mechanicID=$mechanicID) & ($booking.plannedDate=$date))
			$result.ok:=True
			$result.message:="This booking was already recorded."
		Else
			$result.message:="This job already has a booking; rescheduling is not supported."
		End if
		$job.unlock()
		return $result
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
	$booking:=ds.Bookings.new()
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
