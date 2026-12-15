/*
* Author: Zorn
* The language tags in the Zeus view (addon babel_feedback) with two clients: only with tools\mptest-local.ps1 -ZeusView.
* Part of mptest_fnc_scenario and only called from there: uses its local functions and variables. Logged under B05.
*   1 a player switches the language without talking: the tag changes
*   2 the player respawns with the same language: the tag is back
*   3 the player leaves: the tag is gone
*   4 Zeus joins after the player has set the language: the tag is there at once
*   5 a player who isn't Zeus sees no tags
*
* Arguments:
* 0: "before": client 2 is not there yet, "join": client 2 is ready, "end": last thing in the round, client 2 leaves <STRING>
*
* Return Value:
* None
*
* Example:
* "before" call mptest_fnc_scenarioZeus;
*
* Public: No
*/

// a tag has to follow within this many ms
#define TAG_LIMIT 2000

params ["_phase"];

if ( isNil "acrex_babel_feedback_fnc_getZeusIcons" ) exitWith {
    if ( _phase isEqualTo "before" ) then { ["B05", false, "Zeus view | this build has no language tags for Zeus"] call _fnc_check };
};

private _fnc_tags = { // [unit, step, argument] -> answer
    params ["_unit"];
    [_unit, "zeusTags", _this select [1], 60] call _fnc_ask
};
private _fnc_since = { params ["_from", "_to"]; private _ms = _to - _from; if ( _ms < -1800000 ) then { _ms = _ms + 3600000 }; _ms };

// game master for a while. Not through mptest_fnc_assignZeus: that one is for the Zeus slots only
private _fnc_makeZeus = {
    params ["_unit"];
    private _curator = (createGroup sideLogic) createUnit ["ModuleCurator_F", [0, 0, 0], [], 0, "NONE"];
    _curator setVariable ["Addons", 3, true];
    _curator setVariable ["Forced", 0, true];
    _curator addCuratorAddons activatedAddons;
    uiSleep 1;
    _unit assignCurator _curator;
    _curator
};
private _fnc_endZeus = {
    params ["_unit", "_curator"];
    [_unit, "close"] call _fnc_tags;
    unassignCurator _curator;
    uiSleep 1;
    deleteVehicle _curator;
};

if ( _phase isEqualTo "before" ) exitWith {
    [_player1, "language", "ru"] call _fnc_tags;
};

// ---------------------------------------------------------------- 4: client 1 set its language before client 2 joined
if ( _phase isEqualTo "join" ) exitWith {
    private _curator = [_player2] call _fnc_makeZeus;
    ([_player2, "open", getPosATL _player1] call _fnc_tags) params [["_open", false], ["_ms", -1]];
    ([_player2, "tags"] call _fnc_tags) params [["_stillOpen", false], ["_setting", "?"], ["_tags", []]];
    ["B05", _open && { _ms >= 0 } && { _ms <= TAG_LIMIT } && { count _tags == 1 } && { (_tags select 0) select 2 isEqualTo "RU" },
        format ["Zeus view, 4: language set before Zeus joined | Zeus interface open %1, tag after %2 ms (limit %3, -1: never), setting %4, [player, alive, tag, language ID] %5", _open, _ms, TAG_LIMIT, _setting, _tags]] call _fnc_check;
    [_player2, _curator] call _fnc_endZeus;
    [_player1, "language", "en"] call _fnc_tags;
};

// ---------------------------------------------------------------- 1: switch without talking, 5: no tags for the player
[_base vectorAdd [0, 10, 0], _base] call _fnc_goTo;
[_player2, "language", "en"] call _fnc_tags;
private _curator = [_player1] call _fnc_makeZeus;
([_player1, "open", _base vectorAdd [0, -4, 0]] call _fnc_tags) params [["_open", false], ["_ms", -1]];
uiSleep 3;
private _before = [_player1, "tags"] call _fnc_tags;

{ [_x, "watch"] call _fnc_tags } forEach [_player1, _player2];
private _switched = ([_player2, "language", "ru"] call _fnc_tags) param [0, 0];
uiSleep 4;
([_player1, "stop"] call _fnc_tags) params [["_changes", []], ["_framesOpen", 0], ["_frames", 0]];
([_player2, "stop"] call _fnc_tags) params [["_changesPlayer", []], ["_framesOpenPlayer", -1], ["_framesPlayer", 0]];

private _delay = -1;
{ if ( (_x select 1) findIf { (_x select 2) isEqualTo "RU" } != -1 ) exitWith { _delay = [_switched, _x select 0] call _fnc_since } } forEach _changes;
private _first = ((_before param [2, []]) param [0, []]) param [2, ""];
["B05", _open && { _first isEqualTo "EN" } && { _delay >= 0 } && { _delay <= TAG_LIMIT },
    format ["Zeus view, 1: language switched without talking | Zeus interface open %1, tag before '%2', 'RU' after %3 ms (limit %4, -1: never), changes %5", _open, _first, _delay, TAG_LIMIT, _changes]] call _fnc_check;
["B05", _framesPlayer > 0 && { _framesOpenPlayer == 0 } && { _changesPlayer findIf { (_x select 1) findIf { (_x select 2) isNotEqualTo "" } != -1 } == -1 },
    format ["Zeus view, 5: no tags for a player | Zeus interface open in %1 of %2 frames", _framesOpenPlayer, _framesPlayer]] call _fnc_check;

// for the picture
"PICTURE zeus" call _fnc_runner;
uiSleep 6;

// ---------------------------------------------------------------- 6: a player in a vehicle
private _vehicle = createVehicle ["B_MRAP_01_F", _base vectorAdd [6, 2, 0], [], 0, "NONE"];
uiSleep 2;
private _inside = ([_player2, "vehicle", _vehicle] call _fnc_tags) param [0, false];
uiSleep 2;
private _tagsInside = ([_player1, "tags"] call _fnc_tags) param [2, []];
["B05", _inside && { count _tagsInside == 1 } && { (_tagsInside select 0) select 2 isEqualTo "RU" },
    format ["Zeus view, 6: player in a vehicle | inside %1, [player, alive, tag, language ID] %2", _inside, _tagsInside]] call _fnc_check;
"PICTURE zeusvehicle" call _fnc_runner;
uiSleep 6;
[_player2, "vehicle", objNull] call _fnc_tags;
deleteVehicle _vehicle;
uiSleep 1;

// ---------------------------------------------------------------- 2: respawn with the same language
// the loadout after a respawn sets English
[_player2, "language", "en"] call _fnc_tags;
uiSleep 3;
private _old = netId _player2;
[_player1, "watch"] call _fnc_tags;
mptest_plannedDeath = true;
[_player2, "respawn", [], 60] call _fnc_ask;
mptest_plannedDeath = false;
uiSleep 2;
([_player1, "stop"] call _fnc_tags) params [["_changes", []]];
private _alive = -1;
_delay = -1;
{
    _x params ["_time", "_units"];
    private _new = _units findIf { (_x select 0) isNotEqualTo _old && { _x select 1 } };
    if ( _new == -1 ) then { continue };
    if ( _alive < 0 ) then { _alive = _time };
    if ( ((_units select _new) select 2) isEqualTo "EN" ) exitWith { _delay = [_alive, _time] call _fnc_since };
} forEach _changes;
["B05", _delay >= 0 && { _delay <= TAG_LIMIT } && { _changes findIf { (_x select 1) findIf { !(_x select 1) && { (_x select 2) isNotEqualTo "" } } != -1 } == -1 },
    format ["Zeus view, 2: respawn with the same language | tag back %1 ms after Zeus sees the new unit (limit %2, -1: never), none on the dead one, changes %3", _delay, TAG_LIMIT, _changes]] call _fnc_check;

// ---------------------------------------------------------------- 3: client 2 leaves, the last thing in the round
[_player1, "watch"] call _fnc_tags;
mptest_plannedDeath = true;
mptest_scenarioUnits set [1, objNull];
_player2 = objNull;
"STOP client2" call _fnc_runner;
private _left = [{ count allPlayers == 1 }, 60] call _fnc_waitFor;
uiSleep 3;
private _after = [_player1, "tags"] call _fnc_tags;
([_player1, "stop"] call _fnc_tags) params [["_changes", []]];
["B05", _left && { (_after param [0, false]) } && { (_after param [2, [0]]) isEqualTo [] },
    format ["Zeus view, 3: the player left | gone from the server %1, players with tags left [player, alive, tag, language ID] %2, changes %3", _left, _after param [2, "?"], _changes]] call _fnc_check;
[_player1, _curator] call _fnc_endZeus;
