#include "..\script_component.hpp"

/*
* Author: Zorn
* Tells every machine which radios of a Radio Station Rack play over its speaker now, and how loud, also players who join later: speaker on, a
* radio in the slot, in Radio Operator Mode. A closed lid doesn't matter. Server only, called when a slot, a mode or a speaker has changed.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_racks_fnc_updateSpeakers
*
* Public: No
*/

params ["_object"];

if (!isServer || { isNull _object } || { (_object getVariable [QGVAR(speakerPoint), ""]) isEqualTo "" } || { !GVAR(hasSpeakers) }) exitWith {};

private _playing = [];
{
    ([_object, _forEachIndex] call FUNC(getSpeaker)) params ["_on", "_volume"];
    if (_on && { _x isNotEqualTo "" && { ([_object, _forEachIndex] call FUNC(getMode)) isNotEqualTo MODE_RELAY } }) then { _playing pushBack [_x, _volume] };
} forEach ([_object] call FUNC(getRadios));

private _old = _object getVariable QGVAR(playing);
private _first = isNil "_old";
if ((_first && { _playing isEqualTo [] }) || { !_first && { _old isEqualTo _playing } }) exitWith {};

_object setVariable [QGVAR(playing), _playing];
private _jipId = format [QGVAR(playing_%1), netId _object];
[QGVAR(playSpeakers), [_object, _playing], _jipId] call CBA_fnc_globalEventJIP;
if (_first) then { [_jipId, _object] call CBA_fnc_removeGlobalEventJIP };
