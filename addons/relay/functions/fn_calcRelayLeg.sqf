#include "..\script_component.hpp"

/*
* Author: Zorn
* Asks for the leg between a radio and a relay, one value per antenna of the radio (acrex_relay_fnc_calcLeg).
*
* Arguments:
* 0: Radio ID <STRING>
* 1: Antennas of the radio, from acrex_relay_fnc_getAntennas <ARRAY>
* 2: Relay ID <NUMBER>
* 3: Antenna of the relay, from acrex_relay_fnc_getRelayAntenna <ARRAY>
* 4: true: radio -> relay, false: relay -> radio <BOOL>
* 5: Frequency in MHz <NUMBER>
* 6: Transmit power of the sending end in mW <NUMBER>
* 7: ASK_ALWAYS, ASK_REJECTED or ASK_NEVER <NUMBER> (default: ASK_ALWAYS)
*
* Return Value:
* Signals in dBm, -992 while unknown <ARRAY of NUMBERs>
*
* Example:
* [_txId, _txAntennas, 0, _relayAntenna, true, 60, 5000] call acrex_relay_fnc_calcRelayLeg
*
* Public: No
*/

params ["_radioId", "_antennas", "_relayId", "_relayAntennaData", "_toRelay", "_frequency", "_power", ["_ask", ASK_ALWAYS]];
_relayAntennaData params ["_relayPos", "_relayDir", "_relayAntenna"];

private _leg = [];
{
    _x params ["_antenna", "", "_pos", "_dir"];
    _leg pushBack (if (_toRelay) then {
        [
            format ["acrex_relay_%1_%2_%3", _radioId, _forEachIndex, _relayId],
            _pos, _dir, _antenna,
            _relayPos, _relayDir, _relayAntenna,
            _frequency, _power, acre_sys_signal_signalModel, _ask
        ] call FUNC(calcLeg)
    } else {
        [
            format ["acrex_relay_%1_%2_%3", _relayId, _radioId, _forEachIndex],
            _relayPos, _relayDir, _relayAntenna,
            _pos, _dir, _antenna,
            _frequency, _power, acre_sys_signal_signalModel, _ask
        ] call FUNC(calcLeg)
    });
} forEach _antennas;

_leg
