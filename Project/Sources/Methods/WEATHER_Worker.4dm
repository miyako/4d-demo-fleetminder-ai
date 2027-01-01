#DECLARE($window : Integer)
var $service : cs.WeatherService
var $result : Object
$service:=cs.WeatherService.new()
$result:=$service.current()
CALL FORM($window; "WEATHER_Show"; $result)
