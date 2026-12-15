#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows the coverage page the user works on (acrex_debug_diaryPage: "controls" or "paths") in the map's diary again.
* Changing a record's text makes the map screen drop the open entry, so every update calls this afterwards.
* Does nothing while the map is closed.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_debug_fnc_coverageDiaryShow
*
* Public: No
*/

if (!visibleMap || { isNil QGVAR(diaryRecord) }) exitWith {};

private _record = GVAR(diaryRecord);
if (missionNamespace getVariable [QGVAR(diaryPage), "controls"] == "paths" && { !isNil QGVAR(pathRecord) }) then { _record = GVAR(pathRecord) };
processDiaryLink createDiaryLink [QGVAR(coverage), _record, ""];
