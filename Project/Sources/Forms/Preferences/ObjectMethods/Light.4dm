var $result : Object
$result:=PREF_Write("light"; "/PACKAGE/Settings/appearance.json")
Form.feedback:=$result.message
