#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether the player of this machine is offered the radio check: allowed by the setting for the network checks, with a radio in use, and
* not while talking over a radio.
*
* Arguments:
* 0: Unit <OBJECT>
*
* Return Value:
* Offered <BOOL>
*
* Example:
* [player] call acrex_relay_fnc_canRadioCheck
*
* Public: No
*/

params ["_unit"];

[_unit, "network"] call FUNC(canCheck)
&& { ([] call acre_api_fnc_getCurrentRadio) isNotEqualTo "" }
// the radio the own player sends with. acre_api_fnc_isBroadcasting only knows the other players
&& { (missionNamespace getVariable ["ACRE_BROADCASTING_RADIOID", ""]) isEqualTo "" }
