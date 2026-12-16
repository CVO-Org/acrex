#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets a mounted radio to a channel. A dedicated server can't do that, so a player's machine does (acrex_racks_fnc_setChannel). Server only.
*
* Arguments:
* 0: Radio ID <STRING>
* 1: Channel, from 1 <NUMBER>
*
* Return Value:
* Sent; not for a radio without channels or without a player <BOOL>
*
* Example:
* ["acre_prc152_id_1", 3] call acrex_racks_fnc_sendChannel
*
* Public: No
*/

params ["_radio", "_channel"];

if (_channel < 1 || { getNumber (configFile >> QGVAR(radios) >> ([_radio] call FUNC(getRadioClass)) >> "hasChannels") != 1 }) exitWith { false };

private _players = ([] call CBA_fnc_players) select RACKS_READY;
if (_players isEqualTo []) exitWith {
    WARNING_2("no player there to set radio %1 to channel %2",_radio,_channel);
    false
};
[QGVAR(setChannel), [_radio, _channel], _players select 0] call CBA_fnc_targetEvent;

true
