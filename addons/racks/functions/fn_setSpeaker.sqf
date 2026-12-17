#include "..\script_component.hpp"

/*
* Author: Zorn
* Switches the built-in speaker of a slot on or off, or sets its volume. It stays with the slot, like the mode. Runs on the server; called
* elsewhere, it is sent there. A player's request: acrex_racks_fnc_setSpeakerServer.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Slot, from 0 <NUMBER>
* 2: On <BOOL>, or volume from 0.2 to 1 <NUMBER>
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [_case, 0, true] call acrex_racks_fnc_setSpeaker
*
* Public: Yes
*/

params [["_object", objNull, [objNull]], ["_slot", 0, [0]], ["_value", true, [true, 0]]];

if !(isServer) exitWith {
    [QGVAR(setSpeaker), [_object, _slot, _value]] call CBA_fnc_serverEvent;
    true
};

private _speaker = [_object, _slot] call FUNC(getSpeaker);
private _speakers = +(_object getVariable [QGVAR(speakers), []]);
if (_speaker isEqualTo [] || { _slot < 0 || { _slot >= count _speakers } }) exitWith { false };

if (_value isEqualType true) then { _speaker set [0, _value] } else { _speaker set [1, (_value max 0.2) min 1] };
if ((_speakers select _slot) isEqualTo _speaker) exitWith { true };
_speakers set [_slot, _speaker];
_object setVariable [QGVAR(speakers), _speakers, true];
[_object] call FUNC(updateSpeakers);

true
