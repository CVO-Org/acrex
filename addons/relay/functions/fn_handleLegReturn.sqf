#include "..\script_component.hpp"

/*
* Author: Zorn
* Stores the extension's answer for a leg (callback of acrex_relay_fnc_calcLeg).
* An empty answer (unknown antenna class) counts as no signal, so the leg doesn't stay "still calculating".
*
* Arguments:
* 0: Callback arguments: [leg ID] <ARRAY>
* 1: Extension result: [leg ID, signal in dBm, signal in V] <ARRAY>
*
* Return Value:
* None
*
* Example:
* [["acrex_relay_a_1"], ["acrex_relay_a_1", -85.2, 0.0001]] call acrex_relay_fnc_handleLegReturn
*
* Public: No
*/

params ["_args", "_result"];
_args params ["_id", "_signature", "_ends"];

(GVAR(legs) getOrDefault [_id, [SIGNAL_PENDING, -1, false, -1, [], [], 0]]) params ["", "_requested"];

private _dBm = if (_result isEqualTo []) then {
    WARNING_1("leg %1: no answer from the extension (unknown antenna class?)",_id);
    -999
} else {
    _result select 1
};

private _now = diag_tickTime;
private _duration = _now - (_requested max GVAR(lastAnswer));
GVAR(lastAnswer) = _now;

// the one request for a rejected relay is through; a slow one without contact starts the pause
if (_id isEqualTo (GVAR(rejected) select 0)) then {
    GVAR(rejected) set [0, ""];
    if (_duration > REJECTED_SLOW && { _dBm < LEG_DEAD }) then {
        GVAR(rejected) set [2, _duration];
        GVAR(rejected) set [3, _now];
        GVAR(rejected) set [4, GVAR(rejected) select 5];
    };
};

GVAR(legs) set [_id, [_dBm, _requested, false, _now, _signature, _ends, _duration]];
