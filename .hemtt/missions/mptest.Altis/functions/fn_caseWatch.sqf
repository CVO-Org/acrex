/*
* Author: Zorn
* Notes every change of a portable relay case on this machine with the time, for mptest_fnc_scenarioCase. All machines of
* tools\mptest-local.ps1 run on one PC, so their clocks are the same.
*
* Arguments:
* 0: "now": only the time, "start" or "stop" <STRING>
* 1: Relay case (start) <OBJECT>
* 2: Ground spike (start) <OBJECT>
*
* Return Value:
* now and start: ms since the full hour <NUMBER>
* stop: [[ms since the full hour, [case exists, mounted radios, radio connected according to the case, according to the ground spike]], ...] <ARRAY>
*
* Example:
* ["start", _case, _gsa] call mptest_fnc_caseWatch
*
* Public: No
*/

params ["_action", ["_case", objNull], ["_gsa", objNull]];

if ( _action isEqualTo "stop" ) exitWith {
    removeMissionEventHandler ["EachFrame", missionNamespace getVariable ["mptest_caseHandler", -1]];
    mptest_caseHandler = -1;
    +(missionNamespace getVariable ["mptest_caseChanges", []])
};

// hours left out: a number this big would not be exact any more
systemTimeUTC params ["", "", "", "", "_minute", "_second", "_ms"];
private _now = (_minute * 60 + _second) * 1000 + _ms;
if ( _action isEqualTo "now" ) exitWith { _now };

mptest_caseWatched = [_case, _gsa];
mptest_caseChanges = [];
if ( (missionNamespace getVariable ["mptest_caseHandler", -1]) >= 0 ) then { removeMissionEventHandler ["EachFrame", mptest_caseHandler] };
mptest_caseHandler = addMissionEventHandler ["EachFrame", {
    mptest_caseWatched params ["_case", "_gsa"];
    private _value = [
        !isNull _case,
        ([_case] call acrex_racks_fnc_getRadios) - [""],
        if ( isNull ([_case] call acrex_racks_fnc_getExternalAntenna) ) then { "" } else { ([_case] call acrex_racks_fnc_getRadios) param [0, ""] },
        _gsa getVariable ["acre_sys_gsa_connectedRadio", ""]
    ];
    if ( mptest_caseChanges isEqualTo [] || { ((mptest_caseChanges select (count mptest_caseChanges - 1)) select 1) isNotEqualTo _value } ) then {
        mptest_caseChanges pushBack [["now"] call mptest_fnc_caseWatch, _value];
    };
}];
_now
