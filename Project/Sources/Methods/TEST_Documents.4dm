MESSAGES OFF
var $checks : Collection
var $fleet; $vehicle; $work; $result : Object
var $folder; $suffix; $fleetPath; $vehiclePath; $workPath : Text
var $report : Object
var $i : Integer
var $allPass : Boolean
var $detail; $otherDetail : Collection
var $detailText; $otherText : Text
$checks:=New collection()
$folder:=Folder("/PACKAGE/Data/").path
$suffix:=Generate UUID
$fleetPath:=$folder+"fleet-"+$suffix+".pdf"
$vehiclePath:=$folder+"vehicle-"+$suffix+".pdf"
$workPath:=$folder+"work-"+$suffix+".pdf"
$fleet:=DOC_Report("fleet"; 0; $fleetPath)
TEST_Check($checks; "fleet status PDF exported"; $fleet.ok)
$vehicle:=DOC_Report("vehicle"; ds.Vehicles.query("assetCode = :1"; "WB-101")[0].ID; $vehiclePath)
TEST_Check($checks; "vehicle dossier PDF exported"; $vehicle.ok)
$detail:=DOC_VehicleDetail(ds.Vehicles.query("assetCode = :1"; "WB-101")[0])
$otherDetail:=DOC_VehicleDetail(ds.Vehicles.query("assetCode = :1"; "WB-203")[0])
For ($i; 0; $detail.length-1)
	$detailText:=$detailText+$detail[$i]+" "
End for
For ($i; 0; $otherDetail.length-1)
	$otherText:=$otherText+$otherDetail[$i]+" "
End for
TEST_Check($checks; "dossier includes interrupted assignment"; (Position("North collection"; $detailText)>0) & (Position("Interrupted"; $detailText)>0) & (Position("Alex Morgan"; $detailText)>0))
If (ds.Vehicles.query("assetCode = :1"; "WB-101")[0].status="Safety hold")
	TEST_Check($checks; "dossier includes ongoing hold"; (Position("Open at report date"; $detailText)>0) & (Position("Still held"; $detailText)>0))
Else
	TEST_Check($checks; "dossier includes released hold"; (Position("Released"; $detailText)>0) & (Position("Still held"; $detailText)=0))
End if
TEST_Check($checks; "unrelated vehicle has no assignment or hold"; (Position("No assignments recorded."; $otherText)>0) & (Position("No critical defect holds recorded."; $otherText)>0) & (Position("North collection"; $otherText)=0))
$work:=DOC_WorkOrder(ds.Jobs.all()[0].ID; $workPath)
TEST_Check($checks; "work order PDF exported"; $work.ok)
$result:=DOC_Report("fleet"; 0; $fleetPath)
TEST_Check($checks; "existing PDF is not overwritten"; Not($result.ok))
$result:=DOC_Report("vehicle"; 0; $folder+"invalid-"+$suffix+".pdf")
TEST_Check($checks; "missing vehicle rejected"; Not($result.ok))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "fleetPath"; $fleetPath; "vehiclePath"; $vehiclePath; "workPath"; $workPath; "timestamp"; Timestamp)
File("/PACKAGE/document-report.json").setText(JSON Stringify($report; *))
QUIT 4D
