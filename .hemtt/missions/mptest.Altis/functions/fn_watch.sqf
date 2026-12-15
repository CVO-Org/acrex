/*
* Author: Zorn
* Watches the relays (every machine) and the babel speakers (clients) once a second and logs every change
* as this machine sees it - so the RPTs show whether a change reached every machine:
* - relay added / removed (R06), switched on or off (R04),
* - destroyed: 5 s later the terminal must be gone and the relay inactive (R05, PASS/FAIL),
* - alive again after a repair (R06), with what is left of its racks,
* - a new relay gets its rack radios within 90 s (R06, clients),
* - a remote speaker tracked by babel_feedback (B01), the own speaking language changes (B01),
* - (server) the first player and the rack initialisation of each relay (R09).
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_watch;
*
* Public: No
*/

if !( isNil "mptest_watching" ) exitWith {};
mptest_watching = true;
mptest_watchRelays = createHashMap;
mptest_watchSpeakers = [];
mptest_watchLanguage = -1;
mptest_watchFirst = true;

if ( isServer ) then {
    mptest_firstPlayerTime = -1;
    mptest_racksReady = createHashMap;
};

[{
    // the placed relays register a few frames after the start: not "placed during the mission"
    private _first = mptest_watchFirst || { CBA_missionTime < 30 };
    mptest_watchFirst = false;
    private _relays = missionNamespace getVariable ["acrex_relay_relays", []];
    private _seen = [];

    {
        private _relay = _x;
        private _id = _relay get "id";
        private _object = _relay get "object";
        // with the rack radio switched off a relay is active, but doesn't work; only clients know the radio
        private _works = hasInterface && { [_relay, "", ""] call acrex_relay_fnc_isRelayUsable };
        private _state = [_relay get "active", alive _object, !isNull (_relay getOrDefault ["rackObject", objNull]), _works];
        _seen pushBack _id;
        private _old = mptest_watchRelays getOrDefault [_id, []];
        mptest_watchRelays set [_id, _state];

        if ( _old isEqualTo [] ) then {
            ["R06", "INFO", format ["relay seen | %1 at %2, active %3, alive %4, terminal %5%6", [_relay] call mptest_fnc_relayText,
                (getPosATL _object) apply { round _x }, _state select 0, _state select 1, _state select 2, ["", " (at start)"] select _first]] call mptest_fnc_log;

            // a relay placed during the mission (Zeus): its rack radios must show up on this client
            if ( !_first && { hasInterface } ) then {
                [_relay] spawn {
                    params ["_relay"];
                    private _expected = count getArray (configOf (_relay get "object") >> "acrex_relay_racks");
                    private _end = diag_tickTime + 90;
                    waitUntil { uiSleep 1; count ([_relay] call mptest_fnc_rackRadios) >= _expected || { diag_tickTime > _end } };
                    private _radios = [_relay] call mptest_fnc_rackRadios;
                    ["R06", ["FAIL", "PASS"] select (count _radios >= _expected), format ["new relay radios | %1: %2 of %3 rack radios within 90 s %4",
                        [_relay] call mptest_fnc_relayText, count _radios, _expected, _radios]] call mptest_fnc_log;
                };
            };
            continue;
        };

        _old params ["_wasActive", "_wasAlive", "_hadTerminal", "_didWork"];
        if ( (_state select 0) isNotEqualTo _wasActive ) then {
            ["R04", "INFO", format ["relay switched | %1 active %2 -> %3", [_relay] call mptest_fnc_relayText, _wasActive, _state select 0]] call mptest_fnc_log;
        };
        if ( _works isNotEqualTo _didWork ) then {
            ["R04", "INFO", format ["relay works | %1 works %2 -> %3", [_relay] call mptest_fnc_relayText, _didWork, _works]] call mptest_fnc_log;
        };
        if ( (_state select 2) isNotEqualTo _hadTerminal ) then {
            ["R05", "INFO", format ["terminal | %1 terminal %2 -> %3", [_relay] call mptest_fnc_relayText, _hadTerminal, _state select 2]] call mptest_fnc_log;
        };
        if ( _wasAlive && { !(_state select 1) } ) then {
            ["R05", "INFO", format ["relay destroyed | %1", [_relay] call mptest_fnc_relayText]] call mptest_fnc_log;
            [{
                params ["_relay"];
                private _object = _relay get "object";
                private _terminal = _object getVariable ["acrex_relay_rackObject", _relay getOrDefault ["rackObject", objNull]];
                ["R05", ["FAIL", "PASS"] select (isNull _terminal), format ["terminal deleted | %1: terminal %2 5 s after the destruction",
                    [_relay] call mptest_fnc_relayText, ["still there", "gone"] select (isNull _terminal)]] call mptest_fnc_log;
                ["R05", ["FAIL", "PASS"] select !([_object] call acrex_relay_fnc_isRelayActive), format ["destroyed relay inactive | %1",
                    [_relay] call mptest_fnc_relayText]] call mptest_fnc_log;
            }, [_relay], 5] call CBA_fnc_waitAndExecute;
        };
        if ( !_wasAlive && { _state select 1 } ) then {
            ["R06", "INFO", format ["relay alive again (repair) | %1: active %2, terminal %3, usable for a test pair %4%5", [_relay] call mptest_fnc_relayText,
                _state select 0, _state select 2, [_relay, "", ""] call acrex_relay_fnc_isRelayUsable,
                [" (no rack radios: the relay works with its own power)", ""] select (_state select 2)]] call mptest_fnc_log;
        };
    } forEach _relays;

    {
        ["R06", "INFO", format ["relay gone | id %1 no longer in the list", _x]] call mptest_fnc_log;
        mptest_watchRelays deleteAt _x;
    } forEach ((keys mptest_watchRelays) - _seen);

    // server: rack initialisation of each relay, relative to the first player (dedicated: racks wait for a player)
    if ( isServer ) then {
        if ( mptest_firstPlayerTime < 0 && { ([] call CBA_fnc_players) isNotEqualTo [] } ) then {
            mptest_firstPlayerTime = CBA_missionTime;
            ["R09", "INFO", format ["first player | at mission time %1 s", round CBA_missionTime]] call mptest_fnc_log;
        };
        {
            private _id = _x get "id";
            private _rackObject = _x getOrDefault ["rackObject", objNull];
            if ( _id in mptest_racksReady || { isNull _rackObject } ) then { continue };
            if !( [_rackObject] call acre_api_fnc_areVehicleRacksInitialized ) then { continue };
            private _racks = [_rackObject] call acre_api_fnc_getVehicleRacks;
            if ( _racks isEqualTo [] ) then { continue };
            mptest_racksReady set [_id, CBA_missionTime];
            private _afterPlayer = mptest_firstPlayerTime >= 0 && { CBA_missionTime >= mptest_firstPlayerTime };
            ["R09", ["INFO", ["FAIL", "PASS"] select _afterPlayer] select isDedicated, format ["racks initialised | %1: %2 racks at mission time %3 s, first player at %4 s",
                [_x] call mptest_fnc_relayText, count _racks, round CBA_missionTime, round mptest_firstPlayerTime]] call mptest_fnc_log;
        } forEach _relays;
    };

    if !( hasInterface ) exitWith {};

    // babel: remote speakers tracked by babel_feedback
    private _speakers = missionNamespace getVariable ["acrex_babel_feedback_speakers", []];
    {
        private _language = _x getVariable ["acre_sys_core_languageId", -1];
        ["B01", "INFO", format ["speaker tracked | %1 (%2) speaks language %3 '%4', known to me %5, %6 m away", name _x, side group _x, _language,
            [_language] call acrex_babel_feedback_fnc_getAbbreviation, _language in (missionNamespace getVariable ["ACRE_SPOKEN_LANGUAGES", []]),
            round (_x distance player)]] call mptest_fnc_log;
    } forEach (_speakers - mptest_watchSpeakers);
    mptest_watchSpeakers = +_speakers;

    // own speaking language (B01: it isn't the first spoken one)
    private _language = call acre_api_fnc_babelGetSpeakingLanguageId;
    if ( _language isNotEqualTo mptest_watchLanguage ) then {
        if ( mptest_watchLanguage isNotEqualTo -1 ) then {
            ["B01", "INFO", format ["own language | %1 -> %2 '%3', first spoken %4", mptest_watchLanguage, _language,
                [_language] call acrex_babel_feedback_fnc_getAbbreviation, (missionNamespace getVariable ["ACRE_SPOKEN_LANGUAGES", []]) param [0, -1]]] call mptest_fnc_log;
        };
        mptest_watchLanguage = _language;
    };
}, 1] call CBA_fnc_addPerFrameHandler;
