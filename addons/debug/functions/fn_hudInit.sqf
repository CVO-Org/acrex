#include "..\script_component.hpp"

/*
* Author: Zorn
* Starts the radio HUD on this machine: listens to ACRE2's speaking events and to the other players' reports,
* and updates the HUD every HUD_INTERVAL seconds (acrex_debug_fnc_hudUpdate). Once per machine.
*
* What the HUD shows, one row per radio pair:
*   speaker > listener   radio   signal quality and dBm   path (direct or over a relay)
* This machine's own reception comes from the relay addon's signal function (acrex_relay_lastSignal), which ACRE2
* calls on the listener's machine while someone transmits. With sharing on, every machine sends its rows to the
* others, so a speaker also sees how the others hear them.
*
* Arguments:
* 0: Share this machine's reception with the others <BOOL> (optional, default: true)
* 1: Seconds a row stays after the transmission ended <NUMBER> (optional, default: 5)
*
* Return Value:
* None
*
* Example:
* [true, 5] call acrex_debug_fnc_hudInit
*
* Public: Yes
*/

params [["_share", true, [true]], ["_hold", 5, [0]]];

GVAR(hudShare) = _share;
GVAR(hudHold) = _hold max 1;
GVAR(hudShow) = true;
if (!isNil QGVAR(hudInitDone)) exitWith {};
GVAR(hudInitDone) = true;

// the signal function only keeps its results (acrex_relay_lastSignal) while this is on
EGVAR(relay,trackRelayUse) = true;

GVAR(hudSpeakers) = createHashMap;   // transmitting radio ID -> [unit, still transmitting]
GVAR(hudRows) = createHashMap;       // row key -> [speaker, listener, radio, quality, dBm, path, time, from this machine]
GVAR(hudSent) = createHashMap;       // row key -> time it was last sent to the others
GVAR(hudOwnRadio) = "";              // the radio this player transmits on, "" when not

// someone else transmits: remember whose radio it is, the signal function only knows radio IDs
["acre_remoteStartedSpeaking", {
    params ["_unit", "", ["_radioId", ""]];
    if (_radioId isEqualTo "") exitWith {};
    GVAR(hudSpeakers) set [_radioId, [_unit, true]];
}] call CBA_fnc_addEventHandler;
["acre_remoteStoppedSpeaking", {
    params ["_unit"];
    { if ((_y select 0) isEqualTo _unit) then { _y set [1, false] } } forEach GVAR(hudSpeakers);
}] call CBA_fnc_addEventHandler;

// this player transmits
["acre_startedSpeaking", {
    params ["", "_onRadio", ["_radioId", ""]];
    GVAR(hudOwnRadio) = ["", _radioId] select _onRadio;
}] call CBA_fnc_addEventHandler;
["acre_stoppedSpeaking", { GVAR(hudOwnRadio) = "" }] call CBA_fnc_addEventHandler;

// the others' reception
[QGVAR(hudReport), {
    params ["_key", "_row"];
    _row set [6, diag_tickTime];
    _row set [7, false];
    GVAR(hudRows) set [_key, _row];
}] call CBA_fnc_addEventHandler;

[{ [] call FUNC(hudUpdate) }, HUD_INTERVAL] call CBA_fnc_addPerFrameHandler;
diag_log text format ["[acrex_debug] hud: on, share %1, hold %2 s", _share, GVAR(hudHold)];
