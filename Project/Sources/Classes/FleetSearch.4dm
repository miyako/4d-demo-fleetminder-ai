Function search($term : Text) -> $vehicles : cs.VehiclesSelection
$term:=Trim($term)
If (Length($term)=0)
	$vehicles:=ds.Vehicles.all().orderBy("assetCode")
Else
	$vehicles:=ds.Vehicles.query("assetCode = :1 or description = :1 or department = :1"; "@"+$term+"@").orderBy("assetCode")
End if
