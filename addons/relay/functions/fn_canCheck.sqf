#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether somebody may use a kind of check at a Radio Station Rack (CBA settings "Who can check ...").
*
* Arguments:
* 0: Unit <OBJECT>
* 1: "hardware" or "network" <STRING>
*
* Return Value:
* May use it <BOOL>
*
* Example:
* [player, "network"] call acrex_relay_fnc_canCheck
*
* Public: No
*/

params ["_unit", "_kind"];

switch ([SET(checkNetwork), SET(checkHardware)] select (_kind isEqualTo "hardware")) do {
    case CHECK_EVERYONE: { true };
    case CHECK_HACKERS: { _unit getUnitTrait "UAVHacker" };
    default { false };
}
