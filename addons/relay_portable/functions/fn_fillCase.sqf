#include "..\script_component.hpp"

/*
* Author: Zorn
* Puts the radio from the 3DEN attributes in a relay case at mission start. Server only.
* "Radio at start" (acrex_relay_portable_radio) on the channel "Channel at start" (acrex_relay_portable_channel); "Connect
* ground spike at start" (acrex_relay_portable_connectAtStart) connects the case to the nearest free one, also without a radio.
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_portable_fnc_fillCase
*
* Public: No
*/

params ["_case"];

private _radio = _case getVariable [QGVAR(radio), ""];
// the mission maker chose it for this case: the CBA setting for this kind of radio doesn't count
if (_radio isNotEqualTo "") then {
    if !([_case, _radio, false] call EFUNC(racks,isRadioAllowed)) exitWith {
        WARNING_2("relay case %1: radio at start %2 does not fit in",_case,_radio);
    };
    [_case, 0, _radio, 1 max round (_case getVariable [QGVAR(channel), 1])] call EFUNC(racks,createRadio);
};

if !(_case getVariable [QGVAR(connectAtStart), false]) exitWith {};
// the radio gets the antenna when it is there
private _antennas = [_case] call EFUNC(racks,findAntennas);
if (_antennas isEqualTo []) exitWith { WARNING_1("relay case %1: no free antenna within reach to connect at start",_case); };
[_case, _antennas select 0] call EFUNC(racks,connectServer);
