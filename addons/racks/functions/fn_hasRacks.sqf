#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns whether a Radio Station Rack is connected to an external antenna.
*
* Arguments:
* 0: Antenna <OBJECT>
*
* Return Value:
* Connected <BOOL>
*
* Example:
* [_groundSpike] call acrex_racks_fnc_hasRacks
*
* Public: No
*/

params ["_antenna"];

(_antenna getVariable [QGVAR(connectedRacks), []]) findIf { !isNull _x } != -1
