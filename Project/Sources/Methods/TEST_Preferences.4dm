MESSAGES OFF
var $checks : Collection
var $path : Text
var $result; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$path:=Folder("/PACKAGE/Data/").path+"preference-"+Generate UUID+".json"
$result:=PREF_Read($path)
TEST_Check($checks; "missing preference defaults to light"; $result.ok & ($result.theme="light"))
$result:=PREF_Write("dark"; $path)
TEST_Check($checks; "dark preference saved"; $result.ok)
$result:=PREF_Read($path)
TEST_Check($checks; "saved preference reloaded"; $result.ok & ($result.theme="dark"))
$result:=PREF_Write("invalid"; $path)
TEST_Check($checks; "unsupported preference rejected"; Not($result.ok))
$result:=PREF_Read($path)
TEST_Check($checks; "rejection preserves saved preference"; $result.ok & ($result.theme="dark"))
File($path).setText("{invalid")
$result:=PREF_Read($path)
TEST_Check($checks; "invalid JSON reports an error"; Not($result.ok))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/preferences-report.json").setText(JSON Stringify($report; *))
QUIT 4D
