#include "..\script_component.hpp"

/*
* Author: Zorn
* Applies what Zeus has changed at a Radio Station Rack. Lid and distance don't count here. A radio that is replaced or removed is deleted,
* nobody gets it. What isn't possible any more, because the rack has changed in the meantime, is left out and Zeus gets a message. Server only.
*
* Arguments:
* 0: Unit of the player who is Zeus <OBJECT>
* 1: Object <OBJECT>
* 2: Changes [[key, slot, value], ...], see acrex_racks_fnc_getEditChanges <ARRAY>
*
* Return Value:
* Everything applied <BOOL>
*
* Example:
* [player, _box, [["radio", 0, "ACRE_PRC152"], ["channel", 0, 3]]] call acrex_racks_fnc_editServer
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_object", objNull, [objNull]], ["_changes", [], [[]]]];

if (!isServer || { isNull _unit }) exitWith { false };
// who is Zeus is what the server knows, not what the message says
if (allCurators findIf { (getAssignedCuratorUnit _x) isEqualTo _unit } == -1) exitWith {
    WARNING_2("%1 is no Zeus, changes of %2 refused",_unit,_object);
    false
};
if (!alive _object || { !([_object] call FUNC(isRack)) }) exitWith { false };

private _new = createHashMap;
{
    _x params [["_key", "", [""]], ["_slot", -1, [0]], "_value"];
    if (!isNil "_value") then { _new set [[_key, _slot], _value] };
} forEach _changes;

private _problems = [];
if (["slots", -1] in _new && { !([_object, _new get ["slots", -1]] call FUNC(resize)) }) then { _problems pushBack LSTRING(slotsInUse) };
{
    private _slot = _forEachIndex;
    _x params ["_radio", "_rack", "_state"];
    private _class = [_radio] call FUNC(getRadioClass);
    private _channel = _new getOrDefault [["channel", _slot], 0];

    private _wanted = _new getOrDefault [["radio", _slot], _class];
    // a player can have put in the same kind already
    if (_wanted isNotEqualTo _class) then {
        private _problem = call {
            if (_wanted isNotEqualTo "" && { !([_object, _wanted, false] call FUNC(isRadioAllowed)) }) exitWith { LSTRING(radioNotAllowed) };
            if (_state == STATE_TAKING) exitWith { LSTRING(slotClearing) };
            if (_state == STATE_MOUNTING) exitWith { LSTRING(slotTaken) };
            if (_state == STATE_EMPTY) exitWith {
                [_object, _slot, _wanted, _channel] call FUNC(createRadio);
                ""
            };
            // another script has taken it out, the slot doesn't know yet (acrex_racks_fnc_checkRacks)
            if (toLower ([_rack] call acre_sys_rack_fnc_getMountedRadio) isNotEqualTo _radio) exitWith { LSTRING(radioTaken) };
            [_object, _slot, [[_wanted, _channel], []] select (_wanted isEqualTo "")] call FUNC(clearSlot);
            ""
        };
        if (_problem isEqualTo "") then { _class = _wanted } else { _problems pushBackUnique _problem };
    } else {
        if (_channel > 0 && { _state == STATE_MOUNTED }) then { [_radio, _channel] call FUNC(sendChannel) };
    };

    private _mode = _new getOrDefault [["mode", _slot], ""];
    if (_mode isNotEqualTo "") then {
        private _possible = _mode isNotEqualTo MODE_RELAY || { _class isEqualTo "" || { [_class] call FUNC(canRelay) } };
        if !(_possible && { [_object, _slot, _mode] call FUNC(setMode) }) then { _problems pushBackUnique LSTRING(cantRelay) };
    };

    { if ([_x, _slot] in _new) then { [_object, _slot, _new get [_x, _slot]] call FUNC(setSpeaker) } } forEach ["speaker", "volume"];
} forEach +(_object getVariable [QGVAR(slots), []]);

if (["name", -1] in _new) then { [_object, _new get ["name", -1]] call FUNC(setName) };

if (["antenna", -1] in _new) then {
    if !(_new get ["antenna", -1]) exitWith { [_object] call FUNC(disconnectServer) };
    // connected by a player in the meantime: as wanted
    if (!isNull ([_object] call FUNC(getExternalAntenna))) exitWith {};
    private _antennas = [_object] call FUNC(findAntennas);
    if (_antennas isEqualTo [] || { !([_object, _antennas select 0] call FUNC(connectServer)) }) then { _problems pushBackUnique LSTRING(connectFailed) };
};

{ if ([_x, -1] in _new) then { [_object, _new get [_x, -1]] call (_y select 1) } } forEach GVAR(editLines);

INFO_4("%1 edited by %2: %3, not possible %4",_object,_unit,_changes,_problems);
if (_problems isNotEqualTo []) then { [QGVAR(editMessage), [_problems], _unit] call CBA_fnc_targetEvent };

_problems isEqualTo []
