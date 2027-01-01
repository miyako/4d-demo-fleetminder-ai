Function record($jobID : Integer; $category : Text; $description : Text; $minutes : Integer; $ratePence : Integer; $amountPence : Integer; $operationID : Text) -> $result : Object
var $job : cs.JobsEntity
var $cost : cs.JobCostsEntity
var $existing : cs.JobCostsSelection
var $status : Object
var $amount : Real
var $user : Text
var $locked : Boolean
$result:=New object("ok"; False; "message"; "Job cost was not recorded.")
$description:=Trim($description)
$user:=Current system user
If ((Length($description)=0) | (Length($description)>200) | (Length(Trim($operationID))=0) | (Length($operationID)>60) | (Length(Trim($user))=0))
	$result.message:="Enter a description and valid operation ID."
	return $result
End if
Case of
	: ($category="Labour")
		If (($minutes<=0) | ($minutes>100000) | ($ratePence<=0) | ($ratePence>1000000) | ($amountPence#0))
			$result.message:="Enter positive labour minutes and hourly rate; leave subcontract cost at zero."
			return $result
		End if
		$amount:=Round(($minutes*$ratePence)/60; 0)
	: ($category="Subcontract")
		If (($minutes#0) | ($ratePence#0) | ($amountPence<=0))
			$result.message:="Enter a positive subcontract cost and zero labour minutes and rate."
			return $result
		End if
		$amount:=$amountPence
	Else
		$result.message:="Category must be Labour or Subcontract."
		return $result
End case
If (($amount<=0) | ($amount>1000000000))
	$result.message:="The calculated cost is outside the supported range."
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
	$existing:=ds.JobCosts.query("operationID = :1"; $operationID)
	If ($existing.length>0)
		$cost:=$existing[0]
		If (($cost.jobID=$jobID) & ($cost.category=$category) & ($cost.description=$description) & ($cost.minutes=$minutes) & ($cost.ratePence=$ratePence) & ($cost.amountPence=$amount))
			$result.ok:=True
			$result.message:="This job cost was already recorded."
		Else
			$result.message:="The operation ID has already been used for another request."
		End if
		$job.unlock()
		return $result
	End if
	If ($job.state#"Open")
		$job.unlock()
		$result.message:="Only open jobs can accept costs."
		return $result
	End if
	$cost:=ds.JobCosts.new()
	$cost.jobID:=$job.ID
	$cost.category:=$category
	$cost.description:=$description
	$cost.minutes:=$minutes
	$cost.ratePence:=$ratePence
	$cost.amountPence:=$amount
	$cost.recordedOn:=Current date
	$cost.recordedBy:=$user
	$cost.operationID:=$operationID
	$status:=$cost.save()
	If (Not($status.success))
		throw(1002; "Could not save cost: "+String($status.statusText))
	End if
	$job.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Job cost recorded."
Catch
	If ($locked)
		$job.unlock()
	End if
	$result.message:="Job cost failed: "+String(Last errors[0].message)
End try

Function totalForVehicle($vehicleID : Integer) -> $total : Real
var $jobs : cs.JobsSelection
var $i : Integer
$jobs:=ds.Jobs.query("vehicleID = :1"; $vehicleID)
For ($i; 0; $jobs.length-1)
	$total:=$total+ds.JobCosts.query("jobID = :1"; $jobs[$i].ID).sum("amountPence")
End for
