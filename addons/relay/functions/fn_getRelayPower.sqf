#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the transmit power of a relay over one of its radios: the power of the radio's current channel times the
* relay's power factor, or the relay's own power when it has no radio.
*
* Arguments:
* 0: Relay <HASHMAP>
* 1: Radio ID <STRING> (default: the first one it can forward over)
*
* Return Value:
* Power in mW <NUMBER>
*
* Example:
* [_relay] call acrex_relay_fnc_getRelayPower
*
* Public: No
*/

params ["_relay", "_radio"];

if (isNil "_radio") then { _radio = ([_relay] call FUNC(getForwardRadios)) param [0, ""] };
if (_radio isEqualTo "") exitWith { _relay get "power" };

private _channel = [_radio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
if (isNil "_channel") exitWith { _relay get "power" };

(_channel getVariable ["power", _relay get "power"]) * (_relay get "powerFactor")
