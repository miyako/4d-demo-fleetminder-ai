var $service : cs.RoleService
var $result : Object
$service:=cs.RoleService.new()
$result:=$service.setRole(Form.user; Form.role; Form.reason)
Form.feedback:=$result.message
If ($result.ok)
	Form.rows:=ds.UserRoles.all().orderBy("systemUser")
End if
