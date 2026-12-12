#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the last known signal of one leg (transmitter -> relay or relay -> receiver) and starts a new calculation
* in ACRE2's extension when the last one is older than LEG_INTERVAL - but not while one is still running (the
* extension has one queue, shared with ACRE2's own signals). The extension answers asynchronously
* (acrex_relay_fnc_handleLegReturn); until then -992 ("still calculating") comes back - also when the last value is
* older than LEG_MAX_AGE or was calculated for another frequency or power.
* Calls the extension directly: ACRE2's getSignalCore keeps one result per transmitter and can't be reused for legs.
*
* Arguments:
* 0: Leg ID <STRING>
* 1: Transmitter antenna position ASL <ARRAY>
* 2: Transmitter antenna direction <ARRAY>
* 3: Transmitter antenna class <STRING>
* 4: Receiver antenna position ASL <ARRAY>
* 5: Receiver antenna direction <ARRAY>
* 6: Receiver antenna class <STRING>
* 7: Frequency in MHz <NUMBER>
* 8: Transmit power in mW <NUMBER>
*
* Return Value:
* Signal in dBm, -992 while unknown <NUMBER>
*
* Example:
* ["acrex_relay_a_1", _txPos, _txDir, "ACRE_120CM_VHF_TNC", _rxPos, _rxDir, "ACRE_643CM_VHF_TNC", 60, 5000] call acrex_relay_fnc_calcLeg
*
* Public: No
*/

params ["_id", "_txPos", "_txDir", "_txAntenna", "_rxPos", "_rxDir", "_rxAntenna", "_frequency", "_power"];

(GVAR(legs) getOrDefault [_id, [SIGNAL_PENDING, -1, false, -1, []]]) params ["_dBm", "_requested", "_waiting", "_received", "_signature"];

private _now = diag_tickTime;
private _current = [_frequency, _power];

// one request at a time per leg; LEG_TIMEOUT only for an answer that never comes
private _due = if (_waiting) then { _now - _requested > LEG_TIMEOUT } else { _now - _requested >= LEG_INTERVAL };

if (_due) then {
    GVAR(legs) set [_id, [_dBm, _now, true, _received, _signature]];
    [
        "process_signal",
        [
            acre_sys_signal_signalModel,
            _id,
            _txPos, _txDir, _txAntenna,
            _rxPos, _rxDir, _rxAntenna,
            _frequency,
            _power,
            acre_sys_signal_terrainScaling,
            _now,
            0,
            acre_sys_signal_omnidirectionalRadios
        ],
        2,
        FUNC(handleLegReturn),
        [_id, _current]
    ] call acre_sys_core_fnc_callExt;
};

// an old value (e.g. after a pause in the transmission) or one for another frequency or power doesn't count
if (_now - _received > LEG_MAX_AGE || { _signature isNotEqualTo _current }) exitWith { SIGNAL_PENDING };

_dBm
