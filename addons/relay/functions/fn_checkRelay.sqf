#include "..\script_component.hpp"

/*
* Author: Zorn
* ACE action "Check relay": one progress bar per step (radio, radio switched on, antenna, whole relay, and with relay chains
* the other relays it reaches - only when it works), then a hint with all findings. Calls itself for the next step. Raises the local CBA event "acrex_relay_checked" [object, findings].
*
* Arguments:
* 0: Object of the relay <OBJECT>
* 1: Step <NUMBER> (default: 0)
* 2: Findings so far <ARRAY> (default: [])
*
* Return Value:
* None
*
* Example:
* [cursorObject] call acrex_relay_fnc_checkRelay
*
* Public: No
*/

params ["_object", ["_step", 0], ["_findings", []]];

private _titles = [LSTRING(check_radio), LSTRING(check_radioPower), LSTRING(check_antenna), LSTRING(check_relay)];
if (CHAINS_ON) then {
    // already in the first step, so the values are there in the last one
    if (_step == 0) then { [_object] call FUNC(getConnections) };
    if (_step < 4 || { (_findings select 3) select 0 }) then { _titles pushBack LSTRING(check_connections) };
};

if (_step >= count _titles) exitWith {
    private _lines = _findings apply {
        _x params ["_fine", "_text"];
        format ["<t align='left' color='%1'>%2</t>", ["#ff8a70", "#a5e08c"] select _fine, _text]
    };
    hint parseText (([format ["<t align='left' size='1.2'>%1</t>", localize LSTRING(relay)]] + _lines) joinString "<br/>");
    [ QGVAR(checked), [_object, _findings] ] call CBA_fnc_localEvent;
};

[
    CHECK_STEP_TIME,
    [_object, _step, _findings],
    {
        (_this select 0) params ["_object", "_step", "_findings"];
        [_object, _step + 1, _findings + [[_object, _step] call FUNC(getRelayFindings)]] call FUNC(checkRelay);
    },
    {},
    localize (_titles select _step),
    { alive ((_this select 0) select 0) }
] call ace_common_fnc_progressBar;
