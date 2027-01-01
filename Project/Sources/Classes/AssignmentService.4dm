Function assign($vehicleID : Integer; $driverID : Integer; $route : Text) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $driver : cs.DriversEntity
var $assignment : cs.AssignmentsEntity
var $status : Object
$result:=New object("ok"; False; "message"; "Assignment was not created.")
$vehicle:=ds.Vehicles.get($vehicleID)
$driver:=ds.Drivers.get($driverID)
If (($vehicle=Null) | ($driver=Null))
	$result.message:="Select a vehicle and driver."
	return $result
End if
If (Length(Trim($route))=0)
	$result.message:="Enter a route or operational task."
	return $result
End if
If (($vehicle.status#"Available") | (ds.Defects.query("vehicleID = :1 and severity = :2 and state = :3"; $vehicleID; "Critical"; "Open").length>0))
	$result.message:="This vehicle is not available for duty."
	return $result
End if
If ($driver.status#"Available")
	$result.message:="This driver is already assigned."
	return $result
End if
If (($vehicle.qualification#$driver.qualification) & Not(($vehicle.qualification="Car") & ($driver.qualification="HGV")))
	$result.message:="The driver does not have the required qualification."
	return $result
End if
Try
	ds.startTransaction()
	$assignment:=ds.Assignments.new()
	$assignment.vehicleID:=$vehicle.ID
	$assignment.driverID:=$driver.ID
	$assignment.route:=$route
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
		$result.message:="The assignment could not be committed."
		return $result
	End if
	$result.ok:=True
	$result.message:="Vehicle assigned to "+$route+"."
Catch
	ds.cancelTransaction()
	$result.message:="Assignment failed: "+String(Last errors[0].message)
End try

Function complete($assignmentID : Integer) -> $result : Object
var $assignment : cs.AssignmentsEntity
var $vehicle : cs.VehiclesEntity
var $driver : cs.DriversEntity
var $status : Object
var $inTransaction : Boolean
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
If (($assignment.state#"Active") | ($vehicle.status#"Assigned") | ($driver.status#"Assigned"))
	$result.message:="Only an active, consistent assignment can be completed."
	return $result
End if
If (ds.Defects.query("vehicleID = :1 and severity = :2 and state = :3"; $vehicle.ID; "Critical"; "Open").length>0)
	$result.message:="The vehicle has an open critical defect; it cannot be made available."
	return $result
End if
Try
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
		$result.message:="The completion could not be committed."
		return $result
	End if
	$inTransaction:=False
	$result.ok:=True
	$result.message:="Assignment completed; vehicle and driver are available."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	$result.message:="Assignment completion failed: "+String(Last errors[0].message)
End try
