#include "..\script_component.hpp"

/*
* Author: Zorn
* Puts the radio from the 3DEN attributes in a relay case at mission start. Server only.
* "Radio at start" (acrex_relay_portable_radio) on the channel "Channel at start" (acrex_relay_portable_channel); "Connect
* ground spike at start" (acrex_relay_portable_connectAtStart) then connects it to the nearest free ground spike.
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
if (_radio isEqualTo "") exitWith {};
// the mission maker chose it for this case: the CBA setting for this kind of radio doesn't count
if !([_case, _radio, false] call EFUNC(racks,isRadioAllowed)) exitWith {
    WARNING_2("relay case %1: radio at start %2 does not fit in",_case,_radio);
};

[_case, 0, _radio, 1 max round (_case getVariable [QGVAR(channel), 1])] call EFUNC(racks,createRadio);

if !(_case getVariable [QGVAR(connectAtStart), false]) exitWith {};

// on an empty server the radio waits for the first player. After that it gets its first states from ACRE2 within seconds
[{
    isNull _this || { [_this] call EFUNC(racks,isEmpty) } || { ([_this] call EFUNC(racks,getConnectRadio)) isNotEqualTo "" }
}, {
    if (isNull _this) exitWith {};
    [{ isNull _this || { [[_this] call EFUNC(racks,getConnectRadio)] call EFUNC(racks,isRadioReady) } }, {
        if (isNull _this) exitWith {};
        private _gsa = [_this, [_this] call EFUNC(racks,getConnectRadio)] call EFUNC(racks,findGroundSpike);
        if (isNull _gsa) exitWith { WARNING_1("relay case %1: no free ground spike within reach to connect at start",_this); };
        [_this, _gsa] call EFUNC(racks,connectServer);
    }, _this, 60, {
        WARNING_1("relay case %1: radio at start not ready after 60 s",_this);
    }] call CBA_fnc_waitUntilAndExecute;
}, _case] call CBA_fnc_waitUntilAndExecute;
