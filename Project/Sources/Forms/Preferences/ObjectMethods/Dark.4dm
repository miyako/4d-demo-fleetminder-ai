var $result : Object
$result:=PREF_Write("dark"; "/PACKAGE/Settings/appearance.json")
Form.feedback:=$result.message
