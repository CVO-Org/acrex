#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the position, direction and antenna class of a relay's antenna.
* Determined from the relay object, not by ACRE2's antenna search: that one writes script errors for rack radios.
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* [position ASL <ARRAY>, direction <ARRAY>, antenna class <STRING>] <ARRAY>
*
* Example:
* [_relay] call acrex_relay_fnc_getRelayAntenna
*
* Public: No
*/

params ["_relay"];

private _object = _relay get "object";

[
    (getPosASL _object) vectorAdd [0, 0, _relay get "height"],
    vectorDir _object,
    _relay get "antenna"
]
