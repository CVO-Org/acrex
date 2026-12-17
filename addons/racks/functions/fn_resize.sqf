#include "..\script_component.hpp"

/*
* Author: Zorn
* Changes the number of slots of a Radio Station Rack, for housings that have several sizes: config acrex_racks_maxSlots, and
* acrex_racks_showSize, the function that shows the size (called on the server with [object, slots]). Slots come and go at the end of the
* list. One that holds a radio can't go. Server only.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Slots <NUMBER>
*
* Return Value:
* Has this many slots now <BOOL>
*
* Example:
* [_cabinet, 5] call acrex_racks_fnc_resize
*
* Public: No
*/

params ["_object", "_count"];

private _config = configOf _object;
if (!isServer || { _count < 1 || { _count > getNumber (_config >> QGVAR(maxSlots)) } }) exitWith { false };

private _slots = +(_object getVariable [QGVAR(slots), []]);
private _old = count _slots;
if (_count == _old) exitWith { true };
// also while a radio is on its way in or out
if ((_slots select [_count]) findIf { (_x select SLOT_STATE) != STATE_EMPTY } != -1) exitWith { false };

private _modes = +(_object getVariable [QGVAR(modes), []]);
private _speakers = +(_object getVariable [QGVAR(speakers), []]);
private _mode = ([_object] call FUNC(getModes)) select 0;
for "_i" from _old to (_count - 1) do {
    _slots pushBack ["", "", STATE_EMPTY];
    _modes pushBack _mode;
    _speakers pushBack [false, SPEAKER_VOLUME];
};
_object setVariable [QGVAR(modes), _modes select [0, _count], true];
_object setVariable [QGVAR(speakers), _speakers select [0, _count], true];
_object setVariable [QGVAR(slots), _slots select [0, _count], true];

[_object] call FUNC(showSize);
[_object] call FUNC(updateLook);

// the cable is plugged in somewhere else now
private _antenna = [_object] call FUNC(getExternalAntenna);
if (!isNull _antenna) then { [_object, _antenna] call FUNC(createCable) };

true
