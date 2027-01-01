MESSAGES OFF
var $checks : Collection
var $inspections : cs.InspectionService
var $search : cs.FleetSearch
var $vehicle : cs.VehiclesEntity
var $result; $fleet; $dossier; $counts; $report : Object
var $folder; $suffix; $fleetPath; $dossierPath : Text
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$inspections:=cs.InspectionService.new()
$search:=cs.FleetSearch.new()
$vehicle:=ds.Vehicles.query("assetCode = :1"; "WB-203")[0]
$result:=$inspections.setRequirement($vehicle.ID; "Statutory"; Current date-1; "Report fixture")
TEST_Check($checks; "overdue requirement registered"; $result.ok)
$counts:=$search.boardCounts()
TEST_Check($checks; "report fixture includes blocked vehicle"; ($counts.inspectionBlocked=1) & ($search.displayStatus(ds.Vehicles.get($vehicle.ID)).displayStatus="Inspection blocked"))
$folder:=Folder("/PACKAGE/Data/").path
$suffix:=Generate UUID
$fleetPath:=$folder+"blocked-fleet-"+$suffix+".pdf"
$dossierPath:=$folder+"blocked-dossier-"+$suffix+".pdf"
$fleet:=DOC_Report("fleet"; 0; $fleetPath)
$dossier:=DOC_Report("vehicle"; $vehicle.ID; $dossierPath)
TEST_Check($checks; "inspection-aware fleet PDF exported"; $fleet.ok)
TEST_Check($checks; "inspection-aware dossier PDF exported"; $dossier.ok)
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "available"; $counts.available; "blocked"; $counts.inspectionBlocked; "fleetPath"; $fleetPath; "dossierPath"; $dossierPath; "timestamp"; Timestamp)
File("/PACKAGE/inspection-documents-report.json").setText(JSON Stringify($report; *))
QUIT 4D
