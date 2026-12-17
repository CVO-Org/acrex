#include "..\script_component.hpp"

/*
* Author: Zorn
* The built-in speaker of a slot: whether it is switched on, and its volume. The same on every machine. It only plays with a radio in Radio
* Operator Mode in the slot.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Slot, from 0 <NUMBER> (default: 0)
*
* Return Value:
* [on <BOOL>, volume 0.2 to 1 <NUMBER>], [] for a rack without a speaker, or when ACRE2 can't play it (XEH_preInit) <ARRAY>
*
* Example:
* [_case, 0] call acrex_racks_fnc_getSpeaker
*
* Public: Yes
*/

params [["_object", objNull, [objNull]], ["_slot", 0, [0]]];

if ((_object getVariable [QGVAR(speakerPoint), ""]) isEqualTo "" || { !GVAR(hasSpeakers) }) exitWith { [] };
+((_object getVariable [QGVAR(speakers), []]) param [_slot, [false, SPEAKER_VOLUME]])
