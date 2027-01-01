#DECLARE -> $ok : Boolean
var $vehicle : cs.VehiclesEntity
var $profile : cs.VehicleProfilesEntity
var $driver : cs.DriversEntity
var $part : cs.PartsEntity
var $movement : cs.StockMovementsEntity
var $service : cs.ServiceRecordsEntity
var $fuel : cs.FuelEventsEntity
var $role : cs.UserRolesEntity
var $roleControl : cs.RoleControlEntity
var $bay : cs.BaysEntity
var $mechanic : cs.MechanicsEntity
var $meter : cs.MeterEventsEntity
var $systemUser : Text
var $status : Object
var $codes; $names; $departments; $qualifications; $driverNames; $bayNames; $mechanicNames; $partCodes; $partNames; $openingStock : Collection
var $i; $j : Integer
If (ds.Vehicles.all().length>0)
	return True
End if
If ((ds.Defects.all().length>0) | (ds.Jobs.all().length>0) | (ds.Drivers.all().length>0) | (ds.Assignments.all().length>0) | (ds.Parts.all().length>0) | (ds.Reservations.all().length>0) | (ds.StockMovements.all().length>0) | (ds.ServiceRecords.all().length>0) | (ds.JobTasks.all().length>0) | (ds.FuelEvents.all().length>0) | (ds.UserRoles.all().length>0) | (ds.ReleaseEvents.all().length>0) | (ds.Bays.all().length>0) | (ds.Mechanics.all().length>0) | (ds.Bookings.all().length>0) | (ds.MeterEvents.all().length>0) | (ds.Inspections.all().length>0) | (ds.StockReceipts.all().length>0) | (ds.VehicleProfiles.all().length>0) | (ds.DailyChecks.all().length>0) | (ds.JobCosts.all().length>0) | (ds.EnergyEvents.all().length>0))
	return False
End if
If ((ds.BookingEvents.all().length>0) | (ds.RoleControl.all().length>0) | (ds.RoleEvents.all().length>0) | (ds.IntervalEvents.all().length>0) | (ds.InspectionRequirements.all().length>0) | (ds.StockAdjustments.all().length>0) | (ds.PartIssueCosts.all().length>0) | (ds.JobEstimates.all().length>0) | (ds.ServicePlans.all().length>0))
	return False
End if
$systemUser:=Current system user
If ((Length(Trim($systemUser))=0) | (Length($systemUser)>120))
	return False
End if
$codes:=New collection("WB-101"; "WB-102"; "WB-203"; "WB-204"; "WB-305"; "WB-306"; "WB-407"; "WB-408")
$names:=New collection("Refuse truck"; "Refuse truck"; "Street sweeper"; "Street sweeper"; "Service van"; "Service van"; "Pool car"; "Electric pool car")
$departments:=New collection("Waste"; "Waste"; "Highways"; "Highways"; "Parks"; "Housing"; "Corporate"; "Corporate")
$qualifications:=New collection("HGV"; "HGV"; "HGV"; "HGV"; "Car"; "Car"; "Car"; "Car")
$driverNames:=New collection("Alex Morgan"; "Priya Shah"; "Sam Taylor"; "Jordan Lee"; "Casey Brown"; "Morgan Ellis"; "Avery Green"; "Jamie Patel"; "Riley Hughes"; "Taylor Fox"; "Harper Bell"; "Robin Ward")
$bayNames:=New collection("Bay 1"; "Bay 2"; "Heavy bay")
$mechanicNames:=New collection("Charlie James"; "Drew Wilson"; "Frankie Reed"; "Sidney Khan")
$partCodes:=New collection("BR-100"; "FL-200"; "LT-050"; "TY-18"; "HY-46")
$partNames:=New collection("Brake pad set"; "Engine oil filter"; "Work lamp"; "Commercial tyre"; "Hydraulic fluid")
$openingStock:=New collection(12; 24; 20; 8; 30)
For ($i; 1; 24)
	$codes.push("WB-"+String(500+$i))
	Case of
		: ($i<=6)
			$names.push("Refuse truck")
			$departments.push("Waste")
			$qualifications.push("HGV")
		: ($i<=12)
			$names.push("Street sweeper")
			$departments.push("Highways")
			$qualifications.push("HGV")
		: ($i<=18)
			$names.push("Service van")
			$departments.push("Parks")
			$qualifications.push("Car")
		Else
			$names.push("Pool car")
			$departments.push("Corporate")
			$qualifications.push("Car")
	End case
End for
Try
	ds.startTransaction()
	$role:=ds.UserRoles.new()
	$role.systemUser:=$systemUser
	$role.role:="Supervisor"
	$status:=$role.save()
	If (Not($status.success))
		throw(1008; "Could not save demo supervisor: "+String($status.statusText))
	End if
	$roleControl:=ds.RoleControl.new()
	$status:=$roleControl.save()
	If (Not($status.success))
		throw(1013; "Could not save role control: "+String($status.statusText))
	End if
	For ($i; 0; $bayNames.length-1)
		$bay:=ds.Bays.new()
		$bay.name:=$bayNames[$i]
		$status:=$bay.save()
		If (Not($status.success))
			throw(1009; "Could not save demo bay: "+String($status.statusText))
		End if
	End for
	For ($i; 0; $mechanicNames.length-1)
		$mechanic:=ds.Mechanics.new()
		$mechanic.name:=$mechanicNames[$i]
		$mechanic.skill:="Safety"
		If ($i=3)
			$mechanic.skill:="General"
		End if
		$status:=$mechanic.save()
		If (Not($status.success))
			throw(1010; "Could not save demo mechanic: "+String($status.statusText))
		End if
	End for
	For ($i; 0; $codes.length-1)
		$vehicle:=ds.Vehicles.new()
		$vehicle.assetCode:=$codes[$i]
		$vehicle.description:=$names[$i]
		$vehicle.department:=$departments[$i]
		$vehicle.status:="Available"
		$vehicle.odometer:=25000+($i*3700)
		$vehicle.qualification:=$qualifications[$i]
		$vehicle.energyType:="Diesel"
		If ($vehicle.description="Pool car")
			$vehicle.energyType:="Petrol"
		End if
		If ($vehicle.description="Electric pool car")
			$vehicle.energyType:="Electric"
		End if
		$vehicle.engineHours:=2000+($i*50)
		If ($vehicle.qualification="HGV")
			$vehicle.usageClass:="Heavy"
			$vehicle.serviceDays:=180
			$vehicle.serviceDistance:=10000
			$vehicle.serviceHours:=500
		Else
			$vehicle.usageClass:="Standard"
			$vehicle.serviceDays:=365
			$vehicle.serviceDistance:=15000
			$vehicle.serviceHours:=1000
		End if
		$status:=$vehicle.save()
		If (Not($status.success))
			throw(1001; "Could not save demo vehicle: "+String($status.statusText))
		End if
		$meter:=ds.MeterEvents.new()
		$meter.vehicleID:=$vehicle.ID
		$meter.odometer:=$vehicle.odometer
		$meter.engineHours:=$vehicle.engineHours
		$meter.previousOdometer:=$vehicle.odometer
		$meter.previousHours:=$vehicle.engineHours
		$meter.recordedBy:="Synthetic seed"
		$meter.recordedOn:=Current date
		$meter.source:="Seed"
		$meter.note:="Synthetic opening reading"
		$status:=$meter.save()
		If (Not($status.success))
			throw(1011; "Could not save demo meter reading: "+String($status.statusText))
		End if
		$profile:=ds.VehicleProfiles.new()
		$profile.vehicleID:=$vehicle.ID
		$profile.ownership:="Westborough Services (synthetic)"
		$profile.specification:=$vehicle.description+" / "+$vehicle.energyType
		$profile.warrantyUntil:=Current date+180
		$profile.warrantyReference:="DEMO-WARRANTY-"+$vehicle.assetCode
		$profile.recordedOn:=Current date
		$profile.recordedBy:="Synthetic seed"
		$status:=$profile.save()
		If (Not($status.success))
			throw(1012; "Could not save demo profile: "+String($status.statusText))
		End if
		$service:=ds.ServiceRecords.new()
		$service.vehicleID:=$vehicle.ID
		$service.serviceDate:=Current date-90
		If (($i=1) | ($i=15) | ($i=25))
			$service.serviceDate:=Current date-400
		End if
		$service.reading:=$vehicle.odometer-5000
		$service.engineHours:=$vehicle.engineHours-400
		$service.verified:=True
		$service.verifiedBy:="Synthetic sample"
		$service.reference:="Opening demo history"
		$status:=$service.save()
		If (Not($status.success))
			throw(1005; "Could not save demo service: "+String($status.statusText))
		End if
		If ($vehicle.energyType#"Electric")
			For ($j; 1; 2)
				$fuel:=ds.FuelEvents.new()
				$fuel.vehicleID:=$vehicle.ID
				$fuel.fuelType:=$vehicle.energyType
				$fuel.recordedOn:=Current date-(100-($j*40))
				$fuel.reading:=$vehicle.odometer-(1500-($j*500))
				$fuel.engineHours:=$vehicle.engineHours-(100-($j*40))
				$fuel.hoursKnown:=True
				If ($vehicle.usageClass="Heavy")
					$fuel.centilitres:=25000
					$fuel.costPence:=35000
				Else
					$fuel.centilitres:=4000
					$fuel.costPence:=6000
				End if
				$fuel.operationID:="seed-"+$vehicle.assetCode+"-"+String($j)
				$status:=$fuel.save()
				If (Not($status.success))
					throw(1007; "Could not save demo fuel history: "+String($status.statusText))
				End if
			End for
		End if
	End for
	For ($i; 0; $driverNames.length-1)
		$driver:=ds.Drivers.new()
		$driver.fullName:=$driverNames[$i]
		If (($i<2) | (($i>=4) & ($i<8)))
			$driver.qualification:="HGV"
		Else
			$driver.qualification:="Car"
		End if
		$driver.status:="Available"
		$status:=$driver.save()
		If (Not($status.success))
			throw(1002; "Could not save demo driver: "+String($status.statusText))
		End if
	End for
	For ($i; 0; $partCodes.length-1)
		$part:=ds.Parts.new()
		$part.partCode:=$partCodes[$i]
		$part.description:=$partNames[$i]
		$status:=$part.save()
		If (Not($status.success))
			throw(1003; "Could not save demo part: "+String($status.statusText))
		End if
		$movement:=ds.StockMovements.new()
		$movement.partID:=$part.ID
		$movement.quantity:=$openingStock[$i]
		$movement.kind:="Receipt"
		$movement.recordedOn:=Current date
		$status:=$movement.save()
		If (Not($status.success))
			throw(1004; "Could not save demo stock receipt: "+String($status.statusText))
		End if
	End for
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		return False
	End if
	$ok:=True
Catch
	ds.cancelTransaction()
	File("/PACKAGE/seed-error.log").setText("Seed failed: "+String(Last errors[0].errCode)+" "+String(Last errors[0].message))
	$ok:=False
End try
