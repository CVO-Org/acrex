#include "..\script_component.hpp"

/*
* Author: Zorn
* One step of "Check relay" (acrex_relay_fnc_checkRelay): looks at one part of the relay.
*
* Arguments:
* 0: Object of the relay <OBJECT>
* 1: Step: 0 radio, 1 radio switched on, 2 antenna, 3 the relay as a whole, 4 the other relays it reaches <NUMBER>
*
* Return Value:
* [fine <BOOL>, text <STRING>] <ARRAY>
*
* Example:
* [cursorObject, 0] call acrex_relay_fnc_getRelayFindings
*
* Public: No
*/

params ["_object", "_step"];

private _status = [_object] call FUNC(getRelayStatus);
if (count _status == 0) exitWith { [false, localize LSTRING(finding_notWorking)] };

private _radio = _status get "radio";
private _works = _status get "works";

switch (_step) do {
    case 0: {
        // a relay set up by a script may do without a radio
        if ((_status get "radios") isEqualTo []) exitWith { [_works, localize LSTRING(finding_noRadio)] };
        private _names = (_status get "radios") apply { getText (configFile >> "CfgWeapons" >> ([_x] call acre_api_fnc_getBaseRadio) >> "displayName") };
        [true, format [localize LSTRING(finding_radio), _names joinString ", "]]
    };
    case 1: {
        private _radios = _status get "radios";
        if (_radios isEqualTo []) exitWith { [_works, localize LSTRING(finding_radioPowerNone)] };
        private _count = { [_x] call FUNC(isRadioOn) } count _radios;
        private _on = _count > 0;
        if (_on && { _count < count _radios }) exitWith { [true, format [localize LSTRING(finding_radiosOn), _count, count _radios]] };
        [_on, localize ([LSTRING(finding_radioOff), LSTRING(finding_radioOn)] select _on)]
    };
    case 2: {
        private _antenna = _status get "antenna";
        if (_antenna isEqualTo "") exitWith { [false, localize LSTRING(finding_noAntenna)] };
        // only a hint: a rack works without an external one
        private _isInternal = [_object] call EFUNC(racks,isRack) && { isNull (_status get "groundSpike") };
        [true, format [localize ([LSTRING(finding_antenna), LSTRING(finding_internalAntenna)] select _isInternal), getText (configFile >> "CfgAcreComponents" >> _antenna >> "shortName"), _status get "height"]]
    };
    case 4: {
        ([_object] call FUNC(getConnections)) params ["_connections", "_pending"];
        private _texts = _connections apply {
            _x params ["", "_name", "_to", "_from"];
            switch (true) do {
                case (_from == SIGNAL_NONE): { format [localize LSTRING(connection_outgoing), _name, round _to] };
                case (_to == SIGNAL_NONE): { format [localize LSTRING(connection_incoming), _name, round _from] };
                case (abs (_to - _from) >= LINK_DIFFERENCE): { format [localize LSTRING(connection_both), _name, round _to, round _from] };
                default { format [localize LSTRING(connection), _name, round (_to min _from)] };
            }
        };
        if (_pending) then { _texts pushBack localize LSTRING(connection_pending) };
        if (_texts isEqualTo []) exitWith {
            // nothing wrong with the only relay
            [count (call FUNC(getRelays)) < 2, localize LSTRING(finding_noConnections)]
        };
        [true, format [localize LSTRING(finding_connections), _texts joinString ", "]]
    };
    default {
        // only a mission script can do that, the radio is the switch for players
        if !(_status get "active") exitWith { [false, localize LSTRING(finding_inactive)] };
        if (_radio isEqualTo "" && { (_status get "mode") isEqualTo MODE_TUNED }) exitWith { [false, localize LSTRING(finding_tunedNoRadio)] };
        if (!_works) exitWith { [false, localize LSTRING(finding_notWorking)] };
        private _forwards = (_status get "forwards") apply {
            _x params ["_min", "_max"];
            switch (true) do {
                case (_max >= FREQUENCY_ANY): { localize LSTRING(finding_everyFrequency) };
                case (_min == _max): { format ["%1 MHz", _min toFixed 4] };
                default { format ["%1 - %2 MHz", _min, _max] };
            }
        };
        if (_forwards isEqualTo []) exitWith { [false, localize LSTRING(finding_forwardsNothing)] };
        [true, format ["%1<br/>%2", localize LSTRING(finding_working), format [localize LSTRING(finding_forwards), _forwards joinString ", "]]]
    };
}
