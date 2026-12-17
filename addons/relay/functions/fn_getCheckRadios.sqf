#include "..\script_component.hpp"

/*
* Author: Zorn
* The radios a check of the relay network is for: all that are mounted in a Radio Station Rack, whatever their mode, or the radio a
* player has in use.
*
* Arguments:
* 0: Radio Station Rack, or the player of this machine <OBJECT>
*
* Return Value:
* [[radio ID, antenna class, position ASL of its tip, direction], ...] <ARRAY>
*
* Example:
* [player] call acrex_relay_fnc_getCheckRadios
*
* Public: No
*/

params ["_object"];

if !(_object isKindOf "CAManBase") exitWith { [_object, true] call EFUNC(racks,getRelayRadios) };

private _radio = [] call acre_api_fnc_getCurrentRadio;
if (_radio isEqualTo "") exitWith { [] };
private _antennas = [_radio] call FUNC(getAntennas);
if (_antennas isEqualTo []) exitWith { [] };

(_antennas select 0) params ["_antenna", "", "_tip", "_dir"];
[[_radio, _antenna, _tip, _dir]]
