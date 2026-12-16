#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows Zeus what couldn't be changed: in the Zeus interface, or as a notification when that isn't open.
*
* Arguments:
* 0: Stringtable keys <ARRAY>
*
* Return Value:
* None
*
* Example:
* [["STR_acrex_racks_connectFailed"]] call acrex_racks_fnc_showEditMessage
*
* Public: No
*/

params ["_keys"];

if (!hasInterface) exitWith {};

private _text = (_keys apply { localize _x }) joinString ". ";
if (isNull findDisplay 312) exitWith { [_text] call CBA_fnc_notify };
[objNull, _text] call BIS_fnc_showCuratorFeedbackMessage;
