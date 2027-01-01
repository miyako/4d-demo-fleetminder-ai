MESSAGES OFF
var $checks : Collection
var $roles : cs.RoleService
var $own : cs.UserRolesEntity
var $result; $status; $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
$roles:=cs.RoleService.new()
TEST_Check($checks; "fresh seed"; SEED_Ensure())
$result:=$roles.setRole(Current system user; "Mechanic"; "Attempt last supervisor removal")
TEST_Check($checks; "last supervisor protected"; Not($result.ok) & (ds.UserRoles.query("role = :1"; "Supervisor").length=1))
$own:=ds.UserRoles.query("systemUser = :1"; Current system user)[0]
$own.role:="Mechanic"
$status:=$own.save()
$result:=$roles.setRole("synthetic.user"; "Manager"; "Unauthorised test")
TEST_Check($checks; "non-supervisor role change rejected"; $status.success & Not($result.ok) & (ds.RoleEvents.all().length=0))
$own.role:="Supervisor"
$status:=$own.save()
TEST_Check($checks; "supervisor restored"; $status.success)
$result:=$roles.setRole("synthetic.user"; "Mechanic"; "")
TEST_Check($checks; "role change requires reason"; Not($result.ok))
$result:=$roles.setRole("synthetic.user"; "Mechanic"; "Workshop access")
TEST_Check($checks; "supervisor can assign role"; $result.ok & (ds.UserRoles.query("systemUser = :1 and role = :2"; "synthetic.user"; "Mechanic").length=1) & (ds.RoleEvents.all().length=1))
$result:=$roles.setRole("synthetic.user"; "Mechanic"; "Repeat")
TEST_Check($checks; "same role does not create duplicate history"; $result.ok & (ds.RoleEvents.all().length=1))
$result:=$roles.setRole("synthetic.user"; "Supervisor"; "Deputy supervisor")
TEST_Check($checks; "role transition retains audit"; $result.ok & (ds.RoleEvents.query("subject = :1 and previousRole = :2 and newRole = :3"; "synthetic.user"; "Mechanic"; "Supervisor").length=1))
$result:=$roles.setRole("synthetic.user"; "Disabled"; "Access removed")
TEST_Check($checks; "second supervisor can be disabled"; $result.ok & (ds.RoleEvents.all().length=3))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/roles-report.json").setText(JSON Stringify($report; *))
QUIT 4D
