#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets a Radio Station Rack to Simple or Tuned, also one that isn't a relay yet. Server only.
*
* Arguments:
* 0: Radio Station Rack <OBJECT>
* 1: "simple" or "tuned" <STRING>
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [_box, "tuned"] call acrex_relay_fnc_setRackForwarding
*
* Public: No
*/

params ["_object", "_mode"];

if (!isServer || { !(_mode in [MODE_SIMPLE, MODE_TUNED]) }) exitWith { false };

// for acrex_relay_fnc_followRack and the next look into the window
_object setVariable [QGVAR(mode), _mode, true];
[_object, [["mode", _mode]]] call FUNC(updateRelay);

true
