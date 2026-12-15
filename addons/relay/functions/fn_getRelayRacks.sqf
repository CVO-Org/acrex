#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the racks a relay object starts with, from its 3DEN attributes acrex_relay_radio1.. and acrex_relay_channel1..;
* for a radio without the attribute (placed by Zeus or a script) from the racks in its config (acrex_relay_racks).
* Channels are whole numbers from 1; one above the radio's last channel is limited in acrex_relay_fnc_setRackChannels.
* The number of racks in the config is the limit for that relay size. Server only: the attributes are only known there.
*
* Arguments:
* 0: Relay object <OBJECT>
*
* Return Value:
* [[rack class, radio class, channel], ...] <ARRAY>
*
* Example:
* [_tower] call acrex_relay_fnc_getRelayRacks
*
* Public: No
*/

params ["_object"];

private _racks = [];
{
    _x params ["_rackClass", "_radioClass"];
    private _slot = _forEachIndex + 1;
    private _chosen = _object getVariable [format [QGVAR(radio%1), _slot], _radioClass];
    if (_chosen isEqualTo "") then { continue };    // no radio wanted here

    if (_chosen != _radioClass) then {
        private _config = configFile >> QGVAR(radios) >> _chosen;
        if (isClass _config) then {
            _rackClass = getText (_config >> "rack");
            _radioClass = _chosen;
        } else {
            WARNING_3("%1: relay radio %2 is not listed in acrex_relay_radios - using %3",_object,_chosen,_radioClass);
        };
    };
    private _channel = _object getVariable [format [QGVAR(channel%1), _slot], _slot];
    _racks pushBack [_rackClass, _radioClass, 1 max floor _channel];
} forEach getArray (configOf _object >> QGVAR(racks));

_racks
