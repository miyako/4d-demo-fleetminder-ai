#DECLARE -> $rows : Collection
var $parts : cs.PartsSelection
var $part : cs.PartsEntity
var $inventory : cs.InventoryService
var $i : Integer
$rows:=New collection()
$parts:=ds.Parts.all().orderBy("partCode")
$inventory:=cs.InventoryService.new()
For ($i; 0; $parts.length-1)
	$part:=$parts[$i]
	$rows.push(New object("ID"; $part.ID; "code"; $part.partCode; "description"; $part.description; "available"; $inventory.available($part.ID)))
End for
