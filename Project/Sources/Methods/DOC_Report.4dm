#DECLARE($kind : Text; $vehicleID : Integer; $path : Text) -> $result : Object
var $data; $due : Object
var $vehicle : cs.VehiclesEntity
var $rows : Collection
var $maintenance : cs.MaintenanceService
var $search : cs.FleetSearch
var $counts; $status : Object
var $i; $dueCount; $unknownCount : Integer
$result:=New object("ok"; False; "message"; "Unknown report.")
$data:=New object()
$data.generated:=String(Current date; "yyyy-MM-dd")
Case of
	: ($kind="fleet")
		$search:=cs.FleetSearch.new()
		$counts:=$search.boardCounts()
		$data.title:="Fleet status summary"
		$data.subtitle:="Operational snapshot / all departments"
		$data.label1:="Vehicles"
		$data.value1:=String(ds.Vehicles.all().length)
		$data.label2:="Available / inspection blocked"
		$data.value2:=String($counts.available)+" / "+String($counts.inspectionBlocked)
		$data.label3:="Assigned"
		$data.value3:=String($counts.assigned)
		$data.label4:="Safety hold / workshop"
		$data.value4:=String($counts.safetyHold)
		$rows:=PLANNER_Rows()
		For ($i; 0; $rows.length-1)
			If ($rows[$i].status="Due")
				$dueCount:=$dueCount+1
			Else
				If ($rows[$i].status#"Not due")
					$unknownCount:=$unknownCount+1
				End if
			End if
		End for
		$data.label5:="Service due / unknown"
		$data.value5:=String($dueCount)+" / "+String($unknownCount)
		$data.label6:="Open workshop jobs"
		$data.value6:=String(ds.Jobs.query("state = :1"; "Open").length)
		$data.label7:="Interrupted assignments"
		$data.value7:=String(ds.Assignments.query("state = :1"; "Interrupted").length)
		$data.label8:="Stock issue movements"
		$data.value8:=String(ds.StockMovements.query("kind = :1"; "Issue").length)
		$data.number:="FLEET"
		$data.asset:="ALL ASSETS"
		$data.detailTitle:="Fleet status details"
		$data.lines:=DOC_FleetDetail()
	: ($kind="vehicle")
		$vehicle:=ds.Vehicles.get($vehicleID)
		If ($vehicle=Null)
			$result.message:="Select a vehicle."
			return $result
		End if
		$data.title:="Vehicle dossier"
		$data.subtitle:=$vehicle.assetCode+" / "+$vehicle.description
		$data.label1:="Department"
		$data.value1:=$vehicle.department
		$data.label2:="Status"
		$search:=cs.FleetSearch.new()
		$status:=$search.displayStatus($vehicle)
		$data.value2:=$status.displayStatus
		$data.label3:="Odometer"
		$data.value3:=String($vehicle.odometer)
		$data.label4:="Qualification"
		$data.value4:=$vehicle.qualification
		$data.label5:="Recorded defects"
		$data.value5:=String(ds.Defects.query("vehicleID = :1"; $vehicle.ID).length)
		$data.label6:="Workshop jobs"
		$data.value6:=String(ds.Jobs.query("vehicleID = :1"; $vehicle.ID).length)
		$data.label7:="Assignments"
		$data.value7:=String(ds.Assignments.query("vehicleID = :1"; $vehicle.ID).length)
		$maintenance:=cs.MaintenanceService.new()
		$due:=$maintenance.due($vehicle.ID; Current date)
		$data.label8:="Next service date"
		If ($due.ok)
			$data.value8:=String($due.nextDate; "yyyy-MM-dd")
		Else
			$data.value8:=$due.message
		End if
		$data.number:="DOSSIER"
		$data.asset:=$vehicle.assetCode
		$data.detailTitle:="Vehicle dossier details"
		$data.lines:=DOC_VehicleDetail($vehicle)
	Else
		return $result
End case
$result:=DOC_Render("SummaryReport"; $data; $path)
