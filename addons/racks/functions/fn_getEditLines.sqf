#include "..\script_component.hpp"

/*
* Author: Zorn
* What Zeus can change at a Radio Station Rack, with the values it has now. What a housing doesn't have is left out. On the machine of Zeus.
* Keys: "radio", "channel", "mode", "speaker", "volume" per slot; "slots" (how many), "name", "antenna" and those of acrex_racks_fnc_addEditLine for the rack.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Lines [[key, slot from 0 or -1 for the rack, label, options [[value, text], ...] or [] for a text, current value], ...], slots first <ARRAY>
*
* Example:
* [_box] call acrex_racks_fnc_getEditLines
*
* Public: No
*/

params ["_object"];

private _lines = [];
private _config = configFile >> QGVAR(radios);
// the CBA settings for the kinds of radios are for players only
private _classes = (("true" configClasses _config) apply { configName _x }) select { [_object, _x, false] call FUNC(isRadioAllowed) };
private _withChannels = _classes findIf { getNumber (_config >> _x >> "hasChannels") == 1 } != -1;
private _modes = [_object] call FUNC(getModes);

{
    _x params ["_radio"];
    private _slot = _forEachIndex;
    private _class = [_radio] call FUNC(getRadioClass);

    private _offered = +_classes;
    if (_class isNotEqualTo "") then { _offered pushBackUnique _class };
    private _radios = [["", localize LSTRING(attr_radio_none)]] + (_offered apply { [_x, getText (configFile >> "CfgWeapons" >> _x >> "displayName")] });
    _lines pushBack ["radio", _slot, localize LSTRING(edit_radio), _radios, _class];

    if (_withChannels) then {
        private _channel = "";
        if ("_id_" in _radio && { getNumber (_config >> _class >> "hasChannels") == 1 }) then {
            private _number = [_radio] call acre_api_fnc_getRadioChannel;
            if (_number isEqualType 0 && { _number > 0 }) then { _channel = str _number };
        };
        _lines pushBack ["channel", _slot, localize LSTRING(edit_channel), [], _channel];
    };

    if (count _modes > 1) then {
        private _names = _modes apply { [_x, localize ([LSTRING(mode_operator), LSTRING(mode_relay)] select (_x isEqualTo MODE_RELAY))] };
        _lines pushBack ["mode", _slot, localize LSTRING(edit_mode), _names, [_object, _slot] call FUNC(getMode)];
    };

    private _speaker = [_object, _slot] call FUNC(getSpeaker);
    if (_speaker isNotEqualTo []) then {
        _speaker params ["_on", "_volume"];
        _lines pushBack ["speaker", _slot, localize LSTRING(edit_speaker), [[false, localize LSTRING(edit_off)], [true, localize LSTRING(edit_on)]], _on];
        private _steps = +SPEAKER_STEPS;
        _steps pushBackUnique _volume;
        _steps sort true;
        _lines pushBack ["volume", _slot, localize LSTRING(attr_volume), _steps apply { [_x, format ["%1 %2", round (100 * _x), "%"]] }, _volume];
    };
} forEach (_object getVariable [QGVAR(slots), []]);

private _max = getNumber (configOf _object >> QGVAR(maxSlots));
if (_max > 0) then {
    private _sizes = [];
    for "_i" from 1 to _max do { _sizes pushBack [_i, str _i] };
    _lines pushBack ["slots", -1, localize LSTRING(edit_slots), _sizes, count (_object getVariable [QGVAR(slots), []])];
};
_lines pushBack ["name", -1, localize LSTRING(name), [], [_object] call FUNC(getName)];

private _connected = !isNull ([_object] call FUNC(getExternalAntenna));
private _antenna = if (_connected) then {
    [[true, localize LSTRING(edit_connected)], [false, localize LSTRING(edit_disconnect)]]
} else {
    [[false, localize LSTRING(edit_notConnected)], [true, localize LSTRING(edit_connect)]]
};
_lines pushBack ["antenna", -1, localize LSTRING(edit_antenna), _antenna, _connected];

{
    private _line = [_object] call (_y select 0);
    if (_line isNotEqualTo []) then { _lines pushBack ([_x, -1] + _line) };
} forEach GVAR(editLines);

_lines
