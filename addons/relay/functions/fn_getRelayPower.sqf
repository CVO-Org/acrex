#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the transmit power of a relay: the power of its radio's current channel times its power factor,
* or its own power when it has no radio.
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* Power in mW <NUMBER>
*
* Example:
* [_relay] call acrex_relay_fnc_getRelayPower
*
* Public: No
*/

params ["_relay"];

private _radio = ([_relay] call FUNC(getRelayRadios)) param [0, ""];
if (_radio isEqualTo "") exitWith { _relay get "power" };

private _channel = [_radio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
if (isNil "_channel") exitWith { _relay get "power" };

(_channel getVariable ["power", _relay get "power"]) * (_relay get "powerFactor")
