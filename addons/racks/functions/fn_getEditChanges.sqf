#include "..\script_component.hpp"

/*
* Author: Zorn
* What Zeus has changed in the window: only values that aren't the ones shown when it opened. So what a player has changed in the meantime
* stays as it is. One exception: with a new radio goes the channel that stands in the window, also an unchanged one.
*
* Arguments:
* 0: Lines as the window has shown them (acrex_racks_fnc_getEditLines) <ARRAY>
* 1: Value of each line now <ARRAY>
*
* Return Value:
* Changes [[key, slot, value], ...] <ARRAY>
*
* Example:
* [_lines, _values] call acrex_racks_fnc_getEditChanges
*
* Public: No
*/

params ["_lines", "_values"];

private _changes = [];
private _newRadios = []; // slots
{
    _x params ["_key", "_slot", "", "", "_shown"];
    private _value = _values select _forEachIndex;
    private _changed = _value isNotEqualTo _shown;
    if (_key isEqualTo "radio" && { _changed && { _value isNotEqualTo "" } }) then { _newRadios pushBack _slot };

    if (_key isEqualTo "channel") then {
        _changed = _changed || { _slot in _newRadios };
        _value = round parseNumber _value;
        if (_value < 1) then { _changed = false };
    };
    if (_changed) then { _changes pushBack [_key, _slot, _value] };
} forEach _lines;

_changes
