#include "..\script_component.hpp"

/*
* Author: Zorn
* Where the antenna of a connector box begins: below the tip of the tower's antenna by the length of the ACRE2 antenna, which ACRE2 adds
* along the object's up axis (sys_components fnc_findAntenna). Config acre_antennaPosFnc of the box.
*
* Arguments:
* 0: Box <OBJECT>
*
* Return Value:
* Position ASL <ARRAY>
*
* Example:
* [_box, 0] call acrex_relay_towers_fnc_getAntennaBase
*
* Public: No
*/

params ["_box"];

private _tip = _box getVariable [QGVAR(tip), []];
if (_tip isEqualTo []) exitWith { getPosASL _box };

private _component = getText (configFile >> QEGVAR(racks,antennas) >> typeOf _box >> "component");
_tip vectorDiff (vectorUp _box vectorMultiply getNumber (configFile >> "CfgAcreComponents" >> _component >> "height"))
