Function available($partID : Integer) -> $quantity : Integer
var $movements : cs.StockMovementsSelection
var $reserved : cs.ReservationsSelection
$movements:=ds.StockMovements.query("partID = :1"; $partID)
$reserved:=ds.Reservations.query("partID = :1 and state = :2"; $partID; "Reserved")
$quantity:=$movements.sum("quantity")-$reserved.sum("quantity")

Function issue($partID : Integer; $jobID : Integer; $quantity : Integer; $operationID : Text) -> $result : Object
var $part : cs.PartsEntity
var $job : cs.JobsEntity
var $reservation : cs.ReservationsEntity
var $movement : cs.StockMovementsEntity
var $existing : cs.ReservationsSelection
var $status : Object
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Parts were not issued.")
If (($quantity<=0) | (Length(Trim($operationID))=0))
	$result.message:="Enter a positive quantity and an operation ID."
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
	$existing:=ds.Reservations.query("operationID = :1"; $operationID)
	If ($existing.length>0)
		$reservation:=$existing[0]
		If (($reservation.partID=$partID) & ($reservation.jobID=$jobID) & ($reservation.quantity=$quantity) & ($reservation.state="Consumed"))
			$result.ok:=True
			$result.message:="This issue was already recorded."
		Else
			$result.message:="The operation ID has already been used for another request."
		End if
		$part.unlock()
		return $result
	End if
	If ($job.state#"Open")
		$result.message:="Parts can only be issued to an open job."
		$part.unlock()
		return $result
	End if
	If (This.available($partID)<$quantity)
		$result.message:="There is not enough unreserved stock."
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
		$part.unlock()
		$result.message:="The stock transaction could not be committed."
		return $result
	End if
	$inTransaction:=False
	$part.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Parts issued to the workshop job."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$part.unlock()
	End if
	$result.message:="Stock issue failed: "+String(Last errors[0].message)
End try
