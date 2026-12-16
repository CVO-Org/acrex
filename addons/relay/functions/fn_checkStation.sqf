#include "..\script_component.hpp"

/*
* Author: Zorn
* ACE actions of the submenu "Checks" of a Radio Station Rack, and of "Radio check" for the radio a player has in use: a progress bar, then a hint with the findings. The bar ends as soon as
* everything is there; when the player cancels it nothing more is asked for. Raises the local CBA event "acrex_relay_stationChecked"
* [object, kind, findings].
*
* Arguments:
* 0: Radio Station Rack, or the player of this machine <OBJECT>
* 1: "hardware", "direct" or "chained" <STRING>
*
* Return Value:
* None
*
* Example:
* [_case, "direct"] call acrex_relay_fnc_checkStation
*
* Public: No
*/

params ["_object", "_kind"];

if !([acre_player, ["network", "hardware"] select (_kind isEqualTo "hardware")] call FUNC(canCheck)) exitWith {};

private _title = localize (switch (_kind) do {
    case "hardware": { LSTRING(checkHardware) };
    case "direct": { LSTRING(checkDirect) };
    default { LSTRING(checkChained) };
});
private _check = if (_kind isEqualTo "hardware") then { createHashMap } else { [_object] call FUNC(startNetworkCheck) };
_check set ["title", _title];
_check set ["kind", _kind];
_check set ["object", _object];
_check set ["start", diag_tickTime];

private _fnc_finished = {
    (_this select 0) params ["_check"];
    private _kind = _check get "kind";
    private _object = _check get "object";
    private _findings = if (_kind isEqualTo "hardware") then { [_object] call FUNC(getHardwareFindings) } else { [_check, _kind isEqualTo "chained"] call FUNC(getNetworkFindings) };
    private _lines = _findings apply {
        _x params ["_fine", "_text"];
        format ["<t align='left' color='%1'>%2</t>", ["#ff8a70", "#a5e08c"] select _fine, _text]
    };
    hint parseText (([format ["<t align='left' size='1.2'>%1</t>", _check get "title"]] + _lines) joinString "<br/>");
    [QGVAR(stationChecked), [_object, _kind, _findings]] call CBA_fnc_localEvent;
};

[
    NETWORK_CHECK_TIME + 1,
    [_check, _fnc_finished],
    { _this call ((_this select 0) select 1) },
    // ACE ends the bar early only as a failure: ours when everything is there, the player's when not
    {
        params ["_args", "_elapsed", "", "_reason"];
        if ((_args select 0) getOrDefault ["ready", false]) exitWith { _this call (_args select 1) };
        // ACE's numbers: 1 the bar was closed (Esc), 2 another unit or dead, 3 the rack is gone, 4 the player can't interact (map, vehicle, ...)
        INFO_2("check ended by ACE after %1 s, reason %2",_elapsed,_reason);
    },
    _title,
    {
        (_this select 0) params ["_check"];
        if !(alive (_check get "object")) exitWith { false };
        // nothing is over in a moment
        private _time = diag_tickTime - (_check get "start") >= CHECK_STATION_TIME;
        private _done = if ((_check get "kind") isEqualTo "hardware") then { true } else {
            // the sections between the relays too
            ([_check] call FUNC(runNetworkCheck)) && { (_check get "kind") isEqualTo "direct" || { (GVAR(linkQueue) isEqualTo [] && { GVAR(linkOpen) isEqualTo [] }) || { diag_tickTime > (_check get "until") } } }
        };
        _check set ["ready", _done && _time];
        !(_done && _time)
    },
    // a player can ask about the own radio in a vehicle too
    [[], ["isNotInside", "isNotSitting"]] select (_object isKindOf "CAManBase")
] call ace_common_fnc_progressBar;
