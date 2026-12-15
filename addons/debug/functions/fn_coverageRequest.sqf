#include "..\script_component.hpp"

/*
* Author: Zorn
* Queues one signal calculation: waits while too many are open, remembers it as open, sends it.
* Scheduled only.
*
* Arguments:
* 0: Key <ARRAY> (see acrex_debug_fnc_coverageSend)
* 1: Transmitter position ASL <ARRAY>
* 2: Transmitter antenna <STRING>
* 3: Receiver position ASL <ARRAY>
* 4: Receiver antenna <STRING>
* 5: Frequency in MHz <NUMBER>
* 6: Power in mW <NUMBER>
*
* Return Value:
* None
*
* Example:
* [["d", 0], _txPos, _ant, _rxPos, _ant, 59.375, 5000] call acrex_debug_fnc_coverageRequest
*
* Public: No
*/

params ["_key", "_txPos", "_txAnt", "_rxPos", "_rxAnt", "_f", "_mW"];
private _max = [COVERAGE_PENDING, COVERAGE_PENDING_MP] select isMultiplayer;
waitUntil { count GVAR(pending) < _max || { GVAR(abort) } };
if (GVAR(abort)) exitWith {};
private _args = [_txPos, [0, 1, 0], _txAnt, _rxPos, [0, 1, 0], _rxAnt, _f, _mW];
GVAR(pending) set [_key, _args];
[_key, _args] call FUNC(coverageSend);
