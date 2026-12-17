#include "..\script_component.hpp"

/*
* Author: Zorn
* Starts to mount a radio: takes the slot and hands the rest to acrex_racks_fnc_runJobs. Server only.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Slot, from 0 <NUMBER>
* 2: Radio ID, or a radio class for a new radio <STRING>
* 3: Unit that has the radio, objNull for a new one <OBJECT>
* 4: Channel of a new radio, 0: none <NUMBER> (default: 0)
*
* Return Value:
* None
*
* Example:
* [_box, 0, "acre_prc152_id_1", player] call acrex_racks_fnc_addJob
*
* Public: No
*/

params ["_object", "_slot", "_radio", "_unit", ["_channel", 0]];

GVAR(nextJob) = GVAR(nextJob) + 1;
GVAR(jobs) pushBack createHashMapFromArray [
    ["id",       GVAR(nextJob)],
    ["object",   _object],
    ["slot",     _slot],
    ["radio",    _radio],
    ["unit",     _unit],
    ["new",      isNull _unit],
    ["channel",  _channel],
    ["rack",     ""],
    ["step",     STEP_WAIT],
    ["until",    CBA_missionTime + TIMEOUT_WAIT],
    ["tries",    1],
    // the radio has left the inventory and belongs to the server
    ["released", false],
    // a player's unit that becomes local to the server belongs to somebody who has left
    ["remote",   !local _unit]
];
[_object, _slot, _radio, "", STATE_MOUNTING] call FUNC(setSlot);
