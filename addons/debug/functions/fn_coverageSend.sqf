#include "..\script_component.hpp"

/*
* Author: Zorn
* Sends one signal calculation to ACRE2's extension (process_signal, threaded). The answer lands in
* acrex_debug_answers; a square whose answers are all in is finished and drawn at once.
* An answer to a request that is no longer open (sent again, or a new measurement) is dropped.
*
* Arguments:
* 0: Key: ["t", relay] (transmitter -> relay), ["d", square] (direct), ["r", relay, square] (relay -> square) <ARRAY>
* 1: [tx position ASL, tx direction, tx antenna, rx position ASL, rx direction, rx antenna, frequency MHz, power mW] <ARRAY>
*
* Return Value:
* None
*
* Example:
* [["d", 0], _args] call acrex_debug_fnc_coverageSend
*
* Public: No
*/

params ["_key", "_args"];
// unscheduled: callExt sends first and stores the callback after that, so a script that is paused in between loses the answer
isNil {
    [
        "process_signal",
        [acre_sys_signal_signalModel, str _key] + _args + [acre_sys_signal_terrainScaling, diag_tickTime, 0, acre_sys_signal_omnidirectionalRadios],
        2,
        {
            params ["_cbArgs", "_result"];
            _cbArgs params ["_key", "_run"];
            if (_run != GVAR(run) || { !(_key in GVAR(pending)) }) exitWith {};
            GVAR(pending) deleteAt _key;
            GVAR(answers) set [_key, if (_result isEqualTo []) then { -999 } else { _result select 1 }];
            GVAR(lastAnswer) = diag_tickTime;
            if ((_key select 0) isEqualTo "t") exitWith {};
            private _i = _key select -1;
            private _left = (GVAR(cellLeft) select _i) - 1;
            GVAR(cellLeft) set [_i, _left];
            if (_left == 0) then { [_i] call FUNC(coverageFinishCell) };
        },
        [_key, GVAR(run)]
    ] call acre_sys_core_fnc_callExt;
};
