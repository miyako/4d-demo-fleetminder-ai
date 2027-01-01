Function available($partID : Integer) -> $quantity : Integer
var $movements : cs.StockMovementsSelection
var $reserved : cs.ReservationsSelection
$movements:=ds.StockMovements.query("partID = :1"; $partID)
$reserved:=ds.Reservations.query("partID = :1 and state = :2"; $partID; "Reserved")
$quantity:=$movements.sum("quantity")-$reserved.sum("quantity")

Function registerPart($code : Text; $description : Text) -> $result : Object
var $part : cs.PartsEntity
var $status : Object
$result:=New object("ok"; False; "message"; "Part was not registered.")
$code:=Uppercase(Trim($code))
$description:=Trim($description)
If ((Length($code)=0) | (Length($code)>30) | (Length($description)=0) | (Length($description)>120))
	$result.message:="Enter a part code and description."
	return $result
End if
If (ds.Parts.query("partCode = :1"; $code).length>0)
	$result.message:="That part code already exists."
	return $result
End if
$part:=ds.Parts.new()
$part.partCode:=$code
$part.description:=$description
$status:=$part.save()
If (Not($status.success))
	$result.message:="Part could not be saved: "+String($status.statusText)
	return $result
End if
$result.ok:=True
$result.message:="Part registered with zero stock."

Function receive($partID : Integer; $quantity : Integer; $reference : Text; $operationID : Text) -> $result : Object
var $part : cs.PartsEntity
var $movement : cs.StockMovementsEntity
var $receipt : cs.StockReceiptsEntity
var $existing : cs.StockReceiptsSelection
var $status : Object
var $user : Text
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Stock was not received.")
$reference:=Trim($reference)
$user:=Current system user
If (($quantity<=0) | ($quantity>1000000) | (Length($reference)=0) | (Length($reference)>120) | (Length(Trim($operationID))=0) | (Length($operationID)>60) | (Length(Trim($user))=0))
	$result.message:="Enter a positive quantity, receipt reference and valid operation ID."
	return $result
End if
$part:=ds.Parts.get($partID)
If ($part=Null)
	$result.message:="Select a part."
	return $result
End if
Try
	$status:=$part.lock()
	If (Not($status.success))
		$result.message:="The part is being changed by another process."
		return $result
	End if
	$locked:=True
	$existing:=ds.StockReceipts.query("operationID = :1"; $operationID)
	If ($existing.length>0)
		$receipt:=$existing[0]
		$movement:=ds.StockMovements.get($receipt.movementID)
		If ($movement=Null)
			$result.message:="The existing receipt references a missing movement."
		Else
			If (($movement.partID=$partID) & ($movement.quantity=$quantity) & ($receipt.reference=$reference))
				$result.ok:=True
				$result.message:="This receipt was already recorded."
			Else
				$result.message:="The operation ID has already been used for another request."
			End if
		End if
		$part.unlock()
		return $result
	End if
	ds.startTransaction()
	$inTransaction:=True
	$movement:=ds.StockMovements.new()
	$movement.partID:=$partID
	$movement.quantity:=$quantity
	$movement.kind:="Receipt"
	$movement.recordedOn:=Current date
	$status:=$movement.save()
	If (Not($status.success))
		throw(1001; "Could not save stock movement: "+String($status.statusText))
	End if
	$receipt:=ds.StockReceipts.new()
	$receipt.movementID:=$movement.ID
	$receipt.operationID:=$operationID
	$receipt.reference:=$reference
	$receipt.recordedBy:=$user
	$status:=$receipt.save()
	If (Not($status.success))
		throw(1002; "Could not save receipt: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$part.unlock()
		$result.message:="The stock receipt could not be committed."
		return $result
	End if
	$inTransaction:=False
	$part.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Stock receipt recorded."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$part.unlock()
	End if
	$result.message:="Stock receipt failed: "+String(Last errors[0].message)
End try

Function issue($partID : Integer; $jobID : Integer; $quantity : Integer; $unitPence : Integer; $operationID : Text) -> $result : Object
var $part : cs.PartsEntity
var $job : cs.JobsEntity
var $reservation : cs.ReservationsEntity
var $movement : cs.StockMovementsEntity
var $existing : cs.ReservationsSelection
var $costs : cs.PartIssueCostsSelection
var $cost : cs.PartIssueCostsEntity
var $status : Object
var $total : Real
var $user : Text
var $locked; $jobLocked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Parts were not issued.")
$user:=Current system user
$total:=$quantity*($unitPence*1.0)
If (($quantity<=0) | ($quantity>1000000) | ($unitPence<=0) | ($unitPence>1000000) | ($total>1000000000) | (Length(Trim($operationID))=0) | (Length($operationID)>60) | (Length(Trim($user))=0))
	$result.message:="Enter positive quantity and unit cost, and a valid operation ID."
	return $result
End if
$part:=ds.Parts.get($partID)
$job:=ds.Jobs.get($jobID)
If (($part=Null) | ($job=Null))
	$result.message:="The part or job no longer exists."
	return $result
End if
Try
	$status:=$part.lock()
	If (Not($status.success))
		$result.message:="The part is being changed by another process."
		return $result
	End if
	$locked:=True
	$status:=$job.lock()
	If (Not($status.success))
		$part.unlock()
		$result.message:="The job is being changed by another process."
		return $result
	End if
	$jobLocked:=True
	$status:=$job.reload()
	If (Not($status.success))
		throw(1003; "Could not reload job: "+String($status.statusText))
	End if
	$existing:=ds.Reservations.query("operationID = :1"; $operationID)
	If ($existing.length>0)
		$reservation:=$existing[0]
		$costs:=ds.PartIssueCosts.query("reservationID = :1"; $reservation.ID)
		If (($reservation.partID=$partID) & ($reservation.jobID=$jobID) & ($reservation.quantity=$quantity) & ($reservation.state="Consumed") & ($costs.length=1))
			$cost:=$costs[0]
			If ($cost.unitPence=$unitPence)
				$result.ok:=True
				$result.message:="This issue was already recorded."
			Else
				$result.message:="The operation ID has already been used for another request."
			End if
		Else
			$result.message:="The operation ID is already in use or its cost record is missing."
		End if
		$job.unlock()
		$part.unlock()
		return $result
	End if
	If ((ds.ServicePlans.query("jobID = :1 and state = :2"; $job.ID; "Planned").length>0) & (ds.ServicePlans.query("jobID = :1 and state = :2 and started = :3"; $job.ID; "Planned"; True).length=0))
		$job.unlock()
		$part.unlock()
		$result.message:="Start the preventive service before issuing parts."
		return $result
	End if
	If ($job.state#"Open")
		$result.message:="Parts can only be issued to an open job."
		$job.unlock()
		$part.unlock()
		return $result
	End if
	If (This.available($partID)<$quantity)
		$result.message:="There is not enough unreserved stock."
		$job.unlock()
		$part.unlock()
		return $result
	End if
	ds.startTransaction()
	$inTransaction:=True
	$reservation:=ds.Reservations.new()
	$reservation.partID:=$partID
	$reservation.jobID:=$jobID
	$reservation.quantity:=$quantity
	$reservation.state:="Consumed"
	$reservation.operationID:=$operationID
	$status:=$reservation.save()
	If (Not($status.success))
		throw(1001; "Reservation save failed: "+String($status.statusText))
	End if
	$cost:=ds.PartIssueCosts.new()
	$cost.reservationID:=$reservation.ID
	$cost.unitPence:=$unitPence
	$cost.amountPence:=$total
	$cost.recordedBy:=$user
	$status:=$cost.save()
	If (Not($status.success))
		throw(1004; "Part cost save failed: "+String($status.statusText))
	End if
	$movement:=ds.StockMovements.new()
	$movement.partID:=$partID
	$movement.reservationID:=$reservation.ID
	$movement.quantity:=-$quantity
	$movement.kind:="Issue"
	$movement.recordedOn:=Current date
	$status:=$movement.save()
	If (Not($status.success))
		throw(1002; "Stock issue failed: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$job.unlock()
		$part.unlock()
		$result.message:="The stock transaction could not be committed."
		return $result
	End if
	$inTransaction:=False
	$job.unlock()
	$jobLocked:=False
	$part.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Parts issued to the workshop job."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($jobLocked)
		$job.unlock()
	End if
	If ($locked)
		$part.unlock()
	End if
	$result.message:="Stock issue failed: "+String(Last errors[0].message)
End try

Function adjust($partID : Integer; $quantity : Integer; $reason : Text; $operationID : Text) -> $result : Object
var $part : cs.PartsEntity
var $movement : cs.StockMovementsEntity
var $adjustment : cs.StockAdjustmentsEntity
var $existing : cs.StockAdjustmentsSelection
var $status : Object
var $user : Text
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Stock was not adjusted.")
$reason:=Trim($reason)
$user:=Current system user
If ((Length(Trim($user))=0) | (ds.UserRoles.query("systemUser = :1 and role = :2"; $user; "Supervisor").length#1))
	$result.message:="Only a demo supervisor can adjust stock."
	return $result
End if
If (($quantity=0) | ($quantity< -1000000) | ($quantity>1000000) | (Length($reason)=0) | (Length($reason)>200) | (Length(Trim($operationID))=0) | (Length($operationID)>60))
	$result.message:="Enter a nonzero adjustment, reason and valid operation ID."
	return $result
End if
$part:=ds.Parts.get($partID)
If ($part=Null)
	$result.message:="Select a part."
	return $result
End if
Try
	$status:=$part.lock()
	If (Not($status.success))
		$result.message:="The part is being changed by another process."
		return $result
	End if
	$locked:=True
	$existing:=ds.StockAdjustments.query("operationID = :1"; $operationID)
	If ($existing.length>0)
		$adjustment:=$existing[0]
		$movement:=ds.StockMovements.get($adjustment.movementID)
		If ($movement=Null)
			$result.message:="The existing adjustment references a missing movement."
		Else
			If (($movement.partID=$partID) & ($movement.quantity=$quantity) & ($adjustment.reason=$reason))
				$result.ok:=True
				$result.message:="This adjustment was already recorded."
			Else
				$result.message:="The operation ID has already been used for another request."
			End if
		End if
		$part.unlock()
		return $result
	End if
	If ((This.available($partID)+$quantity)<0)
		$part.unlock()
		$result.message:="The adjustment would consume unavailable or reserved stock."
		return $result
	End if
	ds.startTransaction()
	$inTransaction:=True
	$movement:=ds.StockMovements.new()
	$movement.partID:=$partID
	$movement.quantity:=$quantity
	$movement.kind:="Adjustment"
	$movement.recordedOn:=Current date
	$status:=$movement.save()
	If (Not($status.success))
		throw(1001; "Could not save stock movement: "+String($status.statusText))
	End if
	$adjustment:=ds.StockAdjustments.new()
	$adjustment.movementID:=$movement.ID
	$adjustment.operationID:=$operationID
	$adjustment.reason:=$reason
	$adjustment.recordedBy:=$user
	$status:=$adjustment.save()
	If (Not($status.success))
		throw(1002; "Could not save adjustment history: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$part.unlock()
		$result.message:="The adjustment could not be committed."
		return $result
	End if
	$inTransaction:=False
	$part.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Stock adjustment recorded."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$part.unlock()
	End if
	$result.message:="Stock adjustment failed: "+String(Last errors[0].message)
End try
