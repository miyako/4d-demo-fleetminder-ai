MESSAGES OFF
var $checks : Collection
var $fleet; $vehicle; $work; $result : Object
var $folder; $suffix; $fleetPath; $vehiclePath; $workPath : Text
var $report : Object
var $i : Integer
var $allPass : Boolean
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
