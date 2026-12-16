#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows a message of the module to those who can do something about it: Zeus with the interface open, and the mission
* maker in the editor preview.
*
* Arguments:
* 0: Stringtable key <STRING>
* 1: Value for %1 in the text <ANY>
*
* Return Value:
* None
*
* Example:
* ["STR_acrex_relay_towers_noTower", 50] call acrex_relay_towers_fnc_report
*
* Public: No
*/

params ["_key", "_value"];

if !(hasInterface) exitWith {};

private _text = format [localize _key, _value];

if !(isNull findDisplay 312) exitWith {
    [objNull, _text] call BIS_fnc_showCuratorFeedbackMessage;
};
if (is3DENPreview) then { systemChat _text };
