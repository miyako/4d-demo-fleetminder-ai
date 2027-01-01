var $result : Object
$result:=PREF_Write("inherited"; "/PACKAGE/Settings/appearance.json")
Form.feedback:=$result.message
