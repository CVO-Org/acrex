#include "..\script_component.hpp"

/*
* Author: Zorn
* Server, every frame: radios on their way to a player (acrex_racks_fnc_addHandover). A player who is gone and doesn't have
* the radio doesn't get it any more, it is laid down where it came from. A slow machine is waited for: laid down too early,
* there would be two.
* Known gap: while a machine is connected but doesn't answer for a long time, ACRE2 can delete the radio, which is nowhere. From
* ACRE2's code the player then gets a new one of the same kind (sys_radio fnc_monitorRadiosPFH); not tested.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_racks_fnc_runHandovers
*
* Public: No
*/

private _now = CBA_missionTime;

{
    private _handover = _x;
    private _unit = _handover get "unit";
    private _radio = _handover get "radio";
    // the unit of a player who leaves can be deleted: then the last look at the inventory counts
    if (!isNull _unit) then { _handover set ["seen", [_unit, _radio] call FUNC(hasRadio)] };
    if !([_unit, _handover get "remote"] call FUNC(isGone)) then { continue };

    // what their machine has sent last may still come
    private _since = _handover getOrDefault ["gone", _now, true];
    if (_now - _since <= GONE_TIME) then { continue };

    _handover set ["done", true];
    if (_handover getOrDefault ["seen", false]) then { continue };
    INFO_2("radio %1 laid down, %2 is gone",_radio,_unit);
    [_radio, _handover get "pos"] call FUNC(layDown);
} forEach GVAR(handovers);

GVAR(handovers) = GVAR(handovers) select { !(_x getOrDefault ["done", false]) };
