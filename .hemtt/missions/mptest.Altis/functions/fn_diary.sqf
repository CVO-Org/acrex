/*
* Author: Zorn
* The overview in the map's diary (client): how the test works, with links to the checklist dialog, the checks and the
* teleports - usable without ACE. The tests themselves are player tasks (mptest_fnc_taskClient).
* Does nothing when the player already has it (e.g. kept over a respawn).
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_diary;
*
* Public: No
*/

if ( !hasInterface || { player diarySubjectExists "mptest" } ) exitWith {};

player createDiarySubject ["mptest", "MP-Test"];

private _teleports = ((missionNamespace getVariable ["mptest_points", []]) apply {
    format ["<execute expression='[""%1""] call mptest_fnc_teleport'>%2</execute><br/>", _x select 0, localize format ["STR_mptest_go_%1", _x select 0]]
}) joinString "";

player createDiaryRecord ["mptest", [localize "STR_mptest_ui_overview", format [
    "%1<br/><br/>" +
    "<execute expression='call mptest_fnc_openChecklist'>%2</execute><br/>" +
    "<execute expression='[""demand""] spawn mptest_fnc_runChecks'>%3</execute><br/>" +
    "<execute expression='[""demand-all""] remoteExec [""mptest_fnc_runChecks"", 0]'>%4</execute><br/>" +
    "<execute expression='call mptest_fnc_loadout'>%5</execute><br/><br/>" +
    "<font face='PuristaBold'>%6</font><br/>%7",
    localize "STR_mptest_ui_overviewText", localize "STR_mptest_ui_openChecklist", localize "STR_mptest_ui_checks", localize "STR_mptest_ui_checksAll",
    localize "STR_mptest_ui_radios", localize "STR_mptest_ui_go", _teleports
]]];
