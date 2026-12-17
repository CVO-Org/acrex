#include "..\script_component.hpp"

/*
* Author: Zorn
* The server wants a radio for its rack: takes it out of the unit's inventory and reports it. Runs on the machine of
* the player. Both happen in the same frame, and a dead unit or one without the radio reports that it keeps it.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Radio ID <STRING>
* 2: Job ID <NUMBER>
* 3: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [player, "acre_prc152_id_1", 1, _box] call acrex_racks_fnc_releaseRadio
*
* Public: No
*/

params ["_unit", "_radio", "_id", "_object"];

private _released = alive _unit && { local _unit } && { [_unit, _radio] call FUNC(hasRadio) };
if (_released) then {
    [_unit, _radio] call acre_sys_core_fnc_removeGear;
    _released = !([_unit, _radio] call FUNC(hasRadio));
};

[QGVAR(radioReleased), [_id, _released, _unit, _radio, _object]] call CBA_fnc_serverEvent;
