#include "..\script_component.hpp"

/*
* Author: Zorn
* Turns an object into a Radio Station Rack (RSR) with empty slots. Runs on the server, once per object.
* What is not given comes from the config of the object's class: acrex_racks_slots, acrex_racks_allowedRadios,
* acrex_racks_antenna. A slot gets its ACRE2 rack only when a radio is mounted (acrex_racks_fnc_runJobs).
* Public variables of the object, so that players who join later have them too: acrex_racks_slots (see
* script_component.hpp), acrex_racks_open, acrex_racks_allowedRadios, acrex_racks_antenna.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Settings <HASHMAP or ARRAY of [key, value]> (default: [])
*    "slots"         - number of radios, 1 to 5 <NUMBER>
*    "allowedRadios" - ACRE2 radio classes, [] for all <ARRAY>
*    "antenna"       - antenna without an external one: "radio", the radio's own, or "rack", the vehicle antenna of its
*                      ACRE2 rack <STRING>
*    "open"          - players can reach the radios at the start <BOOL> (default: true)
*    "modes"         - mode per slot at the start, "operator" or "relay"; what is not given starts with the first one of the
*                      housing (config acrex_racks_modes) <ARRAY> (default: [])
*    "name"          - station name <STRING> (default: "", the server numbers it: R1, R2, ...)
*    "speaker"       - memory point of the built-in speaker; any other text: it plays from the object; "" for none <STRING>
*                      (default: as in the housing's config)
*    "speakers"      - speakers at the start, per slot [on, volume 0.2 to 1] <ARRAY> (default: off, 0.6)
*    "reach"         - how far the external antenna can be away, in metres <NUMBER> (default: 0, as in the housing's config)
*    "preset"        - ACRE2 preset of the radios at mission start <STRING> (default: "", as ACRE2 sets it)
*
* Return Value:
* Is a Radio Station Rack now <BOOL>
*
* Example:
* [_box, [["slots", 2]]] call acrex_racks_fnc_initRack
*
* Public: No
*/

params [["_object", objNull, [objNull]], ["_settings", [], [createHashMap, []]]];

if (!isServer || { isNull _object } || { [_object] call FUNC(isRack) }) exitWith { false };

if (_settings isEqualType []) then { _settings = createHashMapFromArray _settings };
private _config = configOf _object;

private _count = round (_settings getOrDefault ["slots", getNumber (_config >> QGVAR(slots))]);
if (_count < 1 || { _count > MAX_SLOTS }) exitWith {
    ERROR_2("%1: a Radio Station Rack has 1 to 5 slots, not %2",_object,_count);
    false
};

private _antenna = _settings getOrDefault ["antenna", getText (_config >> QGVAR(antenna))];
if !(_antenna in [ANTENNA_RADIO, ANTENNA_RACK]) then { _antenna = ANTENNA_RADIO };

private _slots = [];
for "_i" from 1 to _count do { _slots pushBack ["", "", STATE_EMPTY] };

_object setVariable [QGVAR(allowedRadios), _settings getOrDefault ["allowedRadios", getArray (_config >> QGVAR(allowedRadios))], true];
_object setVariable [QGVAR(antenna), _antenna, true];
_object setVariable [QGVAR(open), _settings getOrDefault ["open", true], true];
private _reach = _settings getOrDefault ["reach", 0];
if (_reach > 0) then { _object setVariable [QGVAR(reach), _reach, true] };
private _speakers = _settings getOrDefault ["speakers", []];
_object setVariable [QGVAR(speakerPoint), _settings getOrDefault ["speaker", getText (_config >> QGVAR(speaker))], true];
_object setVariable [QGVAR(speakers), (_slots apply { 0 }) apply { [false, SPEAKER_VOLUME] }, true];
_object setVariable [QGVAR(slots), _slots, true];

private _possible = [_object] call FUNC(getModes);
private _wanted = _settings getOrDefault ["modes", []];
private _modes = [];
for "_i" from 0 to (_count - 1) do {
    private _mode = _wanted param [_i, ""];
    _modes pushBack ([_possible select 0, _mode] select (_mode in _possible));
};
_object setVariable [QGVAR(modes), _modes, true];

GVAR(racks) pushBack _object;
[_object] call FUNC(showSize);
[_object] call FUNC(updateLook);
{
    _x params [["_on", false], ["_volume", SPEAKER_VOLUME]];
    [_object, _forEachIndex, _volume] call FUNC(setSpeaker);
    [_object, _forEachIndex, _on] call FUNC(setSpeaker);
} forEach _speakers;
[_object, _settings getOrDefault ["name", ""]] call FUNC(setName);

// a destroyed one: acrex_racks_fnc_checkRacks
_object addEventHandler ["Deleted", { [_this select 0] call FUNC(clearRack) }];

private _preset = _settings getOrDefault ["preset", ""];
if (_preset isNotEqualTo "") then { [_object, _preset] call acre_api_fnc_setVehicleRacksPreset };

// ACRE2 only adds racks to an object it has prepared, and a player's machine does that
[_object, {}] call FUNC(initRacks);

true
