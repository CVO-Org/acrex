/*
* Author: Zorn
* Link "Set up and take me there": builds the scene of a test, resets its task (steps and answers) and takes the player there.
* The same link repeats a task without a restart. The log keeps the earlier answers, the report counts the latest.
*
* Arguments:
* 0: Test id <STRING>
*
* Return Value:
* None
*
* Example:
* ["V01"] spawn mptest_fnc_setup;
*
* Public: No
*/

params ["_id"];

if ( !canSuspend || { missionNamespace getVariable ["mptest_settingUp", false] } ) exitWith {};
mptest_settingUp = true;

call mptest_fnc_clean;

// the task as if nobody had touched it
isNil {
    private _steps = (_id call mptest_fnc_test) get "steps";
    mptest_taskState set [_id, [_steps apply { -1 }, [], "CREATED"]];
    publicVariable "mptest_taskState";
    if ( !isNil "mptest_marks" ) then { mptest_marks deleteAt _id };
};

player setPosATL mptest_scenePos;
player setDir 0;

// tests Z..: relays, all others: Babel
private _ready = [_id] call ([mptest_fnc_sceneBabel, mptest_fnc_sceneRelays] select ("Z" in _id));
[_id, ["FAIL", "INFO"] select _ready, format ["scene | complete %1, %2 speakers, %3 objects", _ready, count mptest_speakers, count mptest_sceneObjects]] call mptest_fnc_log;

mptest_scene = _id;
mptest_settingUp = false;

private _task = mptest_tasks getOrDefault [_id, taskNull];
if ( !isNull _task ) then {
    // the game ignores the task it had last, even when it isn't current any more: taskNull first
    player setCurrentTask taskNull;
    player setCurrentTask _task;
};
openMap false;
systemChat format [localize "STR_mptest_ui_ready", localize ((_id call mptest_fnc_test) get "title")];
