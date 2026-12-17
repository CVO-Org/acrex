#include "..\script_component.hpp"

/*
* Author: Zorn
* What a mission maker has put in a Radio Station Rack: radios at mission start, and the nearest free antenna. Server only.
* The CBA settings for the kinds of radios don't count here.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Per slot [radio class, "" for none; channel], the AN/PRC-77 has no channels <ARRAY>
* 2: Connect to the nearest free antenna, also without a radio <BOOL> (default: false)
*
* Return Value:
* None
*
* Example:
* [_box, [["ACRE_PRC152", 3]], true] call acrex_racks_fnc_fillRack
*
* Public: No
*/

params ["_object", "_radios", ["_connect", false]];

if (!isServer) exitWith {};

{
    _x params [["_radio", ""], ["_channel", 1]];
    if (_radio isEqualTo "") then { continue };
    if !([_object, _radio, false] call FUNC(isRadioAllowed)) then {
        WARNING_3("%1: radio at start %2 does not fit in slot %3",_object,_radio,_forEachIndex);
        continue
    };
    [_object, _forEachIndex, _radio, 1 max round _channel] call FUNC(createRadio);
} forEach _radios;

if (!_connect) exitWith {};
// the radios get the antenna when they are there
private _antennas = [_object] call FUNC(findAntennas);
if (_antennas isEqualTo []) exitWith {
    INFO_1("%1: no free antenna within reach at start, connects when a connector box is added there",_object);
    // the boxes of towers come while the map is searched (XEH_preInit)
    _object setVariable [QGVAR(connectLater), true];
};
[_object, _antennas select 0] call FUNC(connectServer);
