/*
* Author: Zorn
* Whether the first rack radio of a relay is off or on, as this client sees it.
*
* Arguments:
* 0: Variable name of the tower <STRING>
* 1: 0: off, 1: on <NUMBER>
*
* Return Value:
* It is <BOOL>
*
* Example:
* ["relay_medium", 0] call mptest_fnc_rackState;
*
* Public: No
*/

params ["_name", "_wanted"];

private _radios = [_name] call mptest_fnc_rackRadiosOf;
if ( _radios isEqualTo [] ) exitWith { false };

private _state = [_radios select 0, "getOnOffState"] call acre_sys_data_fnc_dataEvent;
!isNil "_state" && { _state isEqualTo _wanted }
