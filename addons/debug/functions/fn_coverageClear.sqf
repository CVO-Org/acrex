#include "..\script_component.hpp"

/*
* Author: Zorn
* Removes the coverage map: stops a running measurement, removes the connections, deletes transmitter, receiver and
* relay markers at once and the squares through the marker queue (a slice per frame), and forgets the results.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call acrex_debug_fnc_coverageClear
*
* Public: Yes
*/

if (GVAR(busy)) then { GVAR(abort) = true };
{ deleteMarkerLocal _x } forEach (GVAR(staticMarkers) + GVAR(pathMarkers));
GVAR(staticMarkers) = [];
GVAR(pathMarkers) = [];
[] call FUNC(coverageClearCells);
GVAR(results) = [];
hintSilent "";
