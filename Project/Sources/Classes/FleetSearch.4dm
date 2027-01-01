Function search($term : Text) -> $vehicles : cs.VehiclesSelection
$term:=Trim($term)
If (Length($term)=0)
	$vehicles:=ds.Vehicles.all().orderBy("assetCode")
Else
	$vehicles:=ds.Vehicles.query("assetCode = :1 or description = :1 or department = :1"; "@"+$term+"@").orderBy("assetCode")
End if

Function boardRows($term : Text) -> $rows : Collection
var $vehicles : cs.VehiclesSelection
var $vehicle : cs.VehiclesEntity
var $inspections : cs.InspectionService
var $block; $displayStatus : Text
var $i : Integer
$rows:=New collection()
$vehicles:=This.search($term)
$inspections:=cs.InspectionService.new()
For ($i; 0; $vehicles.length-1)
	$vehicle:=$vehicles[$i]
	$block:=$inspections.blockingMessage($vehicle.ID)
	$displayStatus:=$vehicle.status
	If (Length($block)>0)
		Case of
			: ($vehicle.status="Available")
				$displayStatus:="Inspection blocked"
			: ($vehicle.status="Assigned")
				$displayStatus:="Assigned / check"
		End case
	End if
	$rows.push(New object("ID"; $vehicle.ID; "assetCode"; $vehicle.assetCode; "description"; $vehicle.description; "department"; $vehicle.department; "status"; $vehicle.status; "displayStatus"; $displayStatus; "odometer"; $vehicle.odometer; "inspectionBlock"; $block))
End for

Function filter($term : Text; $department : Text; $state : Text; $minimum : Integer; $maximum : Integer) -> $result : Object
var $candidates; $matches : Collection
var $row : Object
var $i : Integer
var $departmentMatches; $stateMatches; $minimumMatches; $maximumMatches : Boolean
$result:=New object("ok"; False; "message"; "Search was not run.")
$department:=Trim($department)
$state:=Trim($state)
If (($minimum< -1) | ($maximum< -1) | (($minimum>=0) & ($maximum>=0) & ($minimum>$maximum)))
	$result.message:="Use -1 for no meter limit, or enter a valid minimum and maximum."
	return $result
End if
If (($state#"") & ($state#"Available") & ($state#"Assigned") & ($state#"Safety hold") & ($state#"Inspection blocked"))
	$result.message:="Status must be blank, Available, Assigned, Safety hold or Inspection blocked."
	return $result
End if
$matches:=New collection()
$candidates:=This.boardRows($term)
For ($i; 0; $candidates.length-1)
	$row:=$candidates[$i]
	$departmentMatches:=(Length($department)=0) | (Position(Lowercase($department); Lowercase($row.department))>0)
	$stateMatches:=(Length($state)=0) | ($row.displayStatus=$state)
	If (($state="Assigned") & ($row.status="Assigned"))
		$stateMatches:=True
	End if
	$minimumMatches:=($minimum<0) | ($row.odometer>=$minimum)
	$maximumMatches:=($maximum<0) | ($row.odometer<=$maximum)
	If ($departmentMatches & $stateMatches & $minimumMatches & $maximumMatches)
		$matches.push($row)
	End if
End for
$result.ok:=True
$result.rows:=$matches
$result.message:=String($matches.length)+" matching vehicles."
