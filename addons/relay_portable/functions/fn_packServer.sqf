#include "..\script_component.hpp"

/*
* Author: Zorn
* Packs a relay case up on the server: removes the case (its Deleted handler frees the ground spike and removes
* the relay) and gives the unit the case item. Only once: a second player packing at the same time gets nothing.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Relay case <OBJECT>
*
* Return Value:
* Packed <BOOL>
*
* Example:
* [player, _case] call acrex_relay_portable_fnc_packServer
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_case", objNull, [objNull]]];

if (!isServer || { !alive _case } || { _case getVariable [QGVAR(packed), false] }) exitWith { false };
if (([_case] call FUNC(getCaseRadio)) isNotEqualTo []) exitWith {
    [ QGVAR(notify), [localize LSTRING(removeRadioFirst)], _unit ] call CBA_fnc_targetEvent;
    false
};

_case setVariable [QGVAR(packed), true];
private _item = getText (configOf _case >> QGVAR(item));
deleteVehicle _case;

if (!isNull _unit) then {
    [ QGVAR(giveItem), [_unit, _item], _unit ] call CBA_fnc_targetEvent;
};

true
