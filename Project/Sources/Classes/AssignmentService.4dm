Function assign($vehicleID : Integer; $driverID : Integer; $route : Text; $department : Text; $shift : Text; $interruptedID : Integer) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $driver : cs.DriversEntity
var $assignment : cs.AssignmentsEntity
var $interrupted : cs.AssignmentsEntity
var $status : Object
var $inspections : cs.InspectionService
var $block : Text
var $vehicleLocked; $driverLocked; $interruptedLocked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Assignment was not created.")
$vehicle:=ds.Vehicles.get($vehicleID)
$driver:=ds.Drivers.get($driverID)
If (($vehicle=Null) | ($driver=Null))
	$result.message:="Select a vehicle and driver."
	return $result
End if
$route:=Trim($route)
$department:=Trim($department)
$shift:=Trim($shift)
If ((Length($route)=0) | (Length($route)>120) | (Length($department)=0) | (Length($department)>80) | (Length($shift)=0) | (Length($shift)>80) | ($interruptedID<0))
	$result.message:="Enter a route or task, department and shift."
	return $result
End if
Try
	$status:=$vehicle.lock()
	If (Not($status.success))
		$result.message:="The vehicle is being changed by another process."
		return $result
	End if
	$vehicleLocked:=True
	$status:=$driver.lock()
	If (Not($status.success))
		$vehicle.unlock()
		$result.message:="The driver is being changed by another process."
		return $result
	End if
	$driverLocked:=True
	$status:=$vehicle.reload()
	If (Not($status.success))
		throw(1004; "Could not reload vehicle: "+String($status.statusText))
	End if
	$status:=$driver.reload()
	If (Not($status.success))
		throw(1005; "Could not reload driver: "+String($status.statusText))
	End if
	If (($vehicle.status#"Available") | (ds.Defects.query("vehicleID = :1 and severity = :2 and state = :3"; $vehicleID; "Critical"; "Open").length>0))
		$result.message:="This vehicle is not available for duty."
		$driver.unlock()
		$vehicle.unlock()
		return $result
	End if
	$inspections:=cs.InspectionService.new()
	$block:=$inspections.blockingMessage($vehicleID)
	If (Length($block)>0)
		$result.message:=$block
		$driver.unlock()
		$vehicle.unlock()
		return $result
	End if
	If ($driver.status#"Available")
		$result.message:="This driver is already assigned."
		$driver.unlock()
		$vehicle.unlock()
		return $result
	End if
	If (($vehicle.qualification#$driver.qualification) & Not(($vehicle.qualification="Car") & ($driver.qualification="HGV")))
		$result.message:="The driver does not have the required qualification."
		$driver.unlock()
		$vehicle.unlock()
		return $result
	End if
	If ($interruptedID>0)
		$interrupted:=ds.Assignments.get($interruptedID)
		If ($interrupted=Null)
			$driver.unlock()
			$vehicle.unlock()
			$result.message:="The interrupted assignment no longer exists."
			return $result
		End if
		$status:=$interrupted.lock()
		If (Not($status.success))
			$driver.unlock()
			$vehicle.unlock()
			$result.message:="The interrupted assignment is being changed."
			return $result
		End if
		$interruptedLocked:=True
		$status:=$interrupted.reload()
		If (Not($status.success))
			throw(1006; "Could not reload interrupted assignment: "+String($status.statusText))
		End if
		If (($interrupted.state#"Interrupted") | ($interrupted.vehicleID=$vehicleID) | ($interrupted.route#$route) | ($interrupted.department#$department) | ($interrupted.shift#$shift) | (ds.Assignments.query("replacesID = :1"; $interruptedID).length>0))
			$interrupted.unlock()
			$driver.unlock()
			$vehicle.unlock()
			$result.message:="The route is not interrupted, already has cover, or its details do not match."
			return $result
		End if
	End if
	ds.startTransaction()
	$inTransaction:=True
	$assignment:=ds.Assignments.new()
	$assignment.vehicleID:=$vehicle.ID
	$assignment.driverID:=$driver.ID
	$assignment.route:=$route
	$assignment.department:=$department
	$assignment.shift:=$shift
	If ($interruptedID>0)
		$assignment.replacesID:=$interruptedID
	End if
	$assignment.state:="Active"
	$assignment.assignedOn:=Current date
	$status:=$assignment.save()
	If (Not($status.success))
		throw(1001; "Assignment save failed: "+String($status.statusText))
	End if
	$vehicle.status:="Assigned"
	$status:=$vehicle.save()
	If (Not($status.success))
		throw(1002; "Vehicle save failed: "+String($status.statusText))
	End if
	$driver.status:="Assigned"
	$status:=$driver.save()
	If (Not($status.success))
		throw(1003; "Driver save failed: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		If ($interruptedLocked)
			$interrupted.unlock()
			$interruptedLocked:=False
		End if
		$driver.unlock()
		$vehicle.unlock()
		$result.message:="The assignment could not be committed."
		return $result
	End if
	$inTransaction:=False
	If ($interruptedLocked)
		$interrupted.unlock()
		$interruptedLocked:=False
	End if
	$driver.unlock()
	$driverLocked:=False
	$vehicle.unlock()
	$vehicleLocked:=False
	$result.ok:=True
	$result.message:="Vehicle assigned to "+$route+"."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($interruptedLocked)
		$interrupted.unlock()
	End if
	If ($driverLocked)
		$driver.unlock()
	End if
	If ($vehicleLocked)
		$vehicle.unlock()
	End if
	$result.message:="Assignment failed: "+String(Last errors[0].message)
End try

Function complete($assignmentID : Integer) -> $result : Object
var $assignment : cs.AssignmentsEntity
var $vehicle : cs.VehiclesEntity
var $driver : cs.DriversEntity
var $status : Object
var $inTransaction; $vehicleLocked; $driverLocked : Boolean
$result:=New object("ok"; False; "message"; "Assignment was not completed.")
$assignment:=ds.Assignments.get($assignmentID)
If ($assignment=Null)
	$result.message:="Select an assignment."
	return $result
End if
$vehicle:=ds.Vehicles.get($assignment.vehicleID)
$driver:=ds.Drivers.get($assignment.driverID)
If (($vehicle=Null) | ($driver=Null))
	$result.message:="The assigned vehicle or driver no longer exists."
	return $result
End if
Try
	$status:=$vehicle.lock()
	If (Not($status.success))
		$result.message:="The vehicle is being changed by another process."
		return $result
	End if
	$vehicleLocked:=True
	$status:=$driver.lock()
	If (Not($status.success))
		$vehicle.unlock()
		$result.message:="The driver is being changed by another process."
		return $result
	End if
	$driverLocked:=True
	$status:=$vehicle.reload()
	If (Not($status.success))
		throw(1004; "Could not reload vehicle: "+String($status.statusText))
	End if
	$status:=$driver.reload()
	If (Not($status.success))
		throw(1005; "Could not reload driver: "+String($status.statusText))
	End if
	$status:=$assignment.reload()
	If (Not($status.success))
		throw(1006; "Could not reload assignment: "+String($status.statusText))
	End if
	If (($assignment.vehicleID#$vehicle.ID) | ($assignment.driverID#$driver.ID) | ($assignment.state#"Active") | ($vehicle.status#"Assigned") | ($driver.status#"Assigned"))
		$result.message:="Only an active, consistent assignment can be completed."
		$driver.unlock()
		$vehicle.unlock()
		return $result
	End if
	If (ds.Defects.query("vehicleID = :1 and severity = :2 and state = :3"; $vehicle.ID; "Critical"; "Open").length>0)
		$result.message:="The vehicle has an open critical defect; it cannot be made available."
		$driver.unlock()
		$vehicle.unlock()
		return $result
	End if
	ds.startTransaction()
	$inTransaction:=True
	$assignment.state:="Completed"
	$assignment.completedOn:=Current date
	$status:=$assignment.save()
	If (Not($status.success))
		throw(1001; "Could not complete assignment: "+String($status.statusText))
	End if
	$vehicle.status:="Available"
	$status:=$vehicle.save()
	If (Not($status.success))
		throw(1002; "Could not update vehicle: "+String($status.statusText))
	End if
	$driver.status:="Available"
	$status:=$driver.save()
	If (Not($status.success))
		throw(1003; "Could not update driver: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$driver.unlock()
		$vehicle.unlock()
		$result.message:="The completion could not be committed."
		return $result
	End if
	$inTransaction:=False
	$driver.unlock()
	$driverLocked:=False
	$vehicle.unlock()
	$vehicleLocked:=False
	$result.ok:=True
	$result.message:="Assignment completed; vehicle and driver are available."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($driverLocked)
		$driver.unlock()
	End if
	If ($vehicleLocked)
		$vehicle.unlock()
	End if
	$result.message:="Assignment completion failed: "+String(Last errors[0].message)
End try
