MESSAGES OFF
var $weather : cs.WeatherService
var $good; $bad; $live; $cached; $report : Object
$weather:=cs.WeatherService.new()
$good:=$weather.parse(New object("current"; New object("temperature_2m"; 4.1; "wind_speed_10m"; 9.0; "time"; "2027-01-01T05:15"); "current_units"; New object("temperature_2m"; "°C"; "wind_speed_10m"; "km/h")))
$bad:=$weather.parse(New object("current"; New object("temperature_2m"; 4.1)))
$live:=$weather.current()
$cached:=$weather.current()
$report:=New object("validFixtureAccepted"; $good.ok; "invalidFixtureRejected"; Not($bad.ok); "liveOrCached"; $live; "secondReadCached"; ($cached.message="Cached Open-Meteo conditions."))
File("/PACKAGE/weather-report.json").setText(JSON Stringify($report; *))
QUIT 4D
