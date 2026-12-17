#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether another Radio Station Rack can be connected to an external antenna: it isn't destroyed, has room for one more, and no
* player uses it with their own radio.
*
* Arguments:
* 0: Antenna <OBJECT>
*
* Return Value:
* Free <BOOL>
*
* Example:
* [_groundSpike] call acrex_racks_fnc_isAntennaFree
*
* Public: No
*/

params ["_antenna"];

private _config = configFile >> QGVAR(antennas) >> typeOf _antenna;
if (!alive _antenna || { !isClass _config }) exitWith { false };

private _racks = (_antenna getVariable [QGVAR(connectedRacks), []]) select { !isNull _x };
// ACRE2's mark without one of our racks: a player
if (_racks isEqualTo [] && { (_antenna getVariable ["acre_sys_gsa_connectedRadio", ""]) isNotEqualTo "" }) exitWith { false };

count _racks < (_antenna getVariable [QGVAR(maxRacks), getNumber (_config >> "racks")])
