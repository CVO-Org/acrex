/*
* Author: Zorn
* On a client: the signals over which the two outer relays of the chain test could do without the middle one. The links
* between them come from this client's map, the legs between the own radio and the relay at the other player are calculated.
*
* Arguments:
* 0: ID of the own PRC-152 <STRING>
* 1: Relay ID next to this player <NUMBER>
* 2: Relay ID next to the other player <NUMBER>
*
* Return Value:
* [every value known and without contact <BOOL>, weakest signal with contact in dBm <NUMBER>, [near relay > far relay, far > near,
* own radio > far relay, far relay > own radio] in dBm, -992: unknown] <ARRAY>
*
* Example:
* ["acre_prc152_id_1", 2, 4] call mptest_fnc_chainLinks
*
* Public: No
*/

params ["_radio", "_near", "_far"];

private _limit = ([_radio] call acrex_relay_fnc_getSensitivity) select 0;
private _frequency = ([_radio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX";
private _relays = call acrex_relay_fnc_getRelays;
private _index = _relays findIf { (_x get "id") == _far };
if ( _index == -1 ) exitWith { [false, _limit, []] };
private _relay = _relays select _index;

([_relay] call acrex_relay_fnc_getRelayAntenna) params ["_pos", "_dir", "_antenna"];
private _power = [_relay] call acrex_relay_fnc_getRelayPower;
private _radioPower = ([_radio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "power";

private _values = [-992, -992, -992, -992];
private _id = format ["mptest_chain_%1", diag_frameNo];
private _end = diag_tickTime + 40;
waitUntil {
    uiSleep 0.2;
    // unscheduled, as ACRE2 looks for antennas and asks its extension
    isNil {
        (([_radio] call acrex_relay_fnc_getAntennas) select 0) params ["_ownAntenna", "", "_ownPos", "_ownDir"];
        _values = [
            [_near, _far, _frequency] call acrex_relay_fnc_getLink,
            [_far, _near, _frequency] call acrex_relay_fnc_getLink,
            [_id + "_out", _ownPos, _ownDir, _ownAntenna, _pos, _dir, _antenna, _frequency, _radioPower] call acrex_relay_fnc_calcLeg,
            [_id + "_in", _pos, _dir, _antenna, _ownPos, _ownDir, _ownAntenna, _frequency, _power] call acrex_relay_fnc_calcLeg
        ];
    };
    !(-992 in _values) || { diag_tickTime > _end }
};

[_values findIf { _x == -992 || { _x > _limit } } == -1, _limit, _values]
