/*
* Author: Zorn
* The automatic checks of the MP test (scheduled), on this machine. Runs at start on the server and on every
* client (also after a JIP), and on demand (ACE self-interaction, diary). Logs measured facts under the test ids:
*   E01 versions, mods, role of the machine        E02 radios and preset (clients)
*   R01 relay list as this machine sees it         R02 rack radios per relay
*   R03 R07 R08 signal checks (clients, mptest_fnc_checkSignal)
*   B01 babel                                      L01 L02 speaker station (clients)
* A client asking on demand also starts the checks on the server.
*
* Arguments:
* 0: Reason: "start", "jip", "respawn" (only E01 / E02), "demand", "demand-all", "demand-remote" <STRING> (default: "demand")
*
* Return Value:
* None
*
* Example:
* ["demand"] spawn mptest_fnc_runChecks;
*
* Public: No
*/

params [ ["_reason", "demand", [""]] ];

if ( !canSuspend ) exitWith { [_reason] spawn mptest_fnc_runChecks };

if ( missionNamespace getVariable ["mptest_checksRunning", false] ) exitWith {
    if ( hasInterface ) then { systemChat "MP-Test: Checks laufen schon" };
};
mptest_checksRunning = true;

private _start = diag_tickTime;
private _atStart = _reason in ["start", "jip"];

// ask the server too (a host is the server itself)
if ( _reason isEqualTo "demand" && { !isServer } ) then {
    ["demand-remote"] remoteExec ["mptest_fnc_runChecks", 2];
};
if ( hasInterface ) then { systemChat format ["MP-Test: Checks laufen (%1) ...", _reason] };

private _fnc_waitFor = {
    params ["_condition", "_timeout"];
    private _end = diag_tickTime + _timeout;
    waitUntil { uiSleep 0.5; (call _condition) || { diag_tickTime > _end } };
    call _condition
};

["E01", "INFO", format ["checks start | reason %1, mission time %2 s", _reason, round CBA_missionTime]] call mptest_fnc_log;

// ---------------------------------------------------------------- E01 environment
private _versions = [
    "acrex_main", "acrex_relay", "acrex_babel_feedback", "acre_main", "cba_main", "ace_main", "zen_main"
] apply {
    private _config = configFile >> "CfgPatches" >> _x;
    [_x, ["missing", getText (_config >> "versionStr")] select isClass _config]
};
private _versionText = (_versions apply { format ["%1=%2", _x select 0, _x select 1] }) joinString ", ";
private _required = _versions select { (_x select 0) in ["acrex_main", "acrex_relay", "acrex_babel_feedback", "acre_main", "cba_main"] };
["E01", ["FAIL", "PASS"] select (_required findIf { (_x select 1) isEqualTo "missing" } == -1), "versions | " + _versionText] call mptest_fnc_log;

["E01", "INFO", format ["role | isServer %1, isDedicated %2, hasInterface %3, isMultiplayer %4, didJIP %5, player %6 (%7, %8)",
    isServer, isDedicated, hasInterface, isMultiplayer, didJIP,
    [name player, "-"] select !hasInterface, [vehicleVarName player, "-"] select !hasInterface, [str side group player, "-"] select !hasInterface]] call mptest_fnc_log;
["E01", "INFO", format ["game | %1 %2.%3, %4, mission %5, fps %6, players %7",
    productVersion select 0, (productVersion select 2) / 100, productVersion select 3, worldName, missionName, round diag_fps, count ([] call CBA_fnc_players)]] call mptest_fnc_log;
["E01", ["FAIL", "PASS"] select (missionNamespace getVariable ["mptest_presetOk", false]), "preset mptest | copied and set for PRC-152 and PRC-117F"] call mptest_fnc_log;

// ---------------------------------------------------------------- E02 radios (clients)
if ( hasInterface ) then {
    private _haveIds = [{ count ([] call acre_api_fnc_getCurrentRadioList) >= 3 }, [10, 60] select _atStart] call _fnc_waitFor;
    private _radios = [] call acre_api_fnc_getCurrentRadioList;
    private _bases = _radios apply { [_x] call acre_api_fnc_getBaseRadio };
    private _missing = ["ACRE_PRC343", "ACRE_PRC152", "ACRE_PRC117F"] - _bases;
    ["E02", ["FAIL", "PASS"] select (_missing isEqualTo []), format ["radios | %1, missing %2 (reason %3)", _radios, _missing, _reason]] call mptest_fnc_log;
    {
        private _radio = _x;
        private _base = [_radio] call acre_api_fnc_getBaseRadio;
        if !( _base in ["ACRE_PRC152", "ACRE_PRC117F"] ) then { continue };
        private _channel = [_radio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
        private _frequency = if ( isNil "_channel" ) then { -1 } else { _channel getVariable ["frequencyTX", -1] };
        private _channelNumber = [_radio] call acre_api_fnc_getRadioChannel;
        ["E02", ["FAIL", "PASS"] select (_channelNumber != 1 || { _frequency == (mptest_presetFrequencies select 0) }), format ["preset frequency | %1 channel %2: %3 MHz (channel 1 should be %4)",
            _radio, _channelNumber, _frequency, mptest_presetFrequencies select 0]] call mptest_fnc_log;
    } forEach _radios;
};

// after a respawn only the radios matter
if ( _reason isEqualTo "respawn" ) exitWith {
    ["E01", "INFO", format ["checks done | reason %1, %2 s", _reason, round (diag_tickTime - _start)]] call mptest_fnc_log;
    mptest_checksRunning = false;
};

// ---------------------------------------------------------------- R01 relay list
[{ !isNil "acrex_relay_relays" }, 30] call _fnc_waitFor;
private _relays = call acrex_relay_fnc_getRelays;
["R01", ["FAIL", "PASS"] select (!isNil "acrex_relay_relays"), format ["relay list | %1 relays: %2", count _relays,
    (_relays apply { format ["%1=%2/%3", _x get "id", typeOf (_x get "object"), ["off", "on"] select (_x get "active")] }) joinString ", "]] call mptest_fnc_log;
{
    private _object = _x get "object";
    ["R01", "INFO", format ["relay | %1 at %2, active %3, alive %4, height %5, antenna %6, power %7 mW x %8, radio '%9', terminal %10",
        [_x] call mptest_fnc_relayText, (getPosATL _object) apply { round _x }, _x get "active", alive _object, _x get "height", _x get "antenna",
        _x get "power", _x get "powerFactor", _x get "radio", typeOf (_x getOrDefault ["rackObject", objNull])]] call mptest_fnc_log;
} forEach _relays;

// every relay object in the world is in the list (JIP: the list arrived with the current state)
// allMissionObjects: entities doesn't return static objects like the towers
private _objects = (allMissionObjects "acrex_relay_medium") + (allMissionObjects "acrex_relay_large");
private _unlisted = _objects select { private _o = _x; (_relays findIf { (_x get "object") isEqualTo _o }) == -1 };
["R01", ["FAIL", "PASS"] select (_unlisted isEqualTo []), format ["relay objects listed | %1 relay objects, not in the list: %2", count _objects, _unlisted apply { typeOf _x }]] call mptest_fnc_log;
if ( didJIP && { _atStart } ) then {
    ["R01", "INFO", format ["jip | joined late, sees %1 relays, active: %2", count _relays, _relays apply { _x get "active" }]] call mptest_fnc_log;
};

// ---------------------------------------------------------------- R02 rack radios
// one time limit for all racks, so missing ones don't add up
private _racksUntil = diag_tickTime + ([5, 120] select _atStart);
{
    private _relay = _x;
    private _object = _relay get "object";
    private _expected = count getArray (configOf _object >> "acrex_relay_racks");
    private _terminal = _relay getOrDefault ["rackObject", objNull];

    if !( alive _object ) then {
        ["R02", ["FAIL", "PASS"] select (isNull _terminal), format ["rack radios | %1 destroyed: terminal %2", [_relay] call mptest_fnc_relayText, ["still there", "gone"] select (isNull _terminal)]] call mptest_fnc_log;
        continue;
    };
    if ( _expected == 0 ) then { continue };

    // racks wait for the first player (dedicated) and ACRE2 needs a few seconds per rack
    if ( hasInterface ) then {
        [{ count ([_relay] call mptest_fnc_rackRadios) >= _expected }, (_racksUntil - diag_tickTime) max 1] call _fnc_waitFor;
    };
    private _radios = [_relay] call mptest_fnc_rackRadios;
    private _frequencies = _radios apply {
        private _channel = [_x, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
        if ( isNil "_channel" ) then { -1 } else { _channel getVariable ["frequencyTX", -1] }
    };
    private _states = _radios apply { private _s = [_x, "getOnOffState"] call acre_sys_data_fnc_dataEvent; if ( isNil "_s" ) then { -1 } else { _s } };
    private _text = format ["rack radios | %1: %2 of %3 (%4), channel frequency %5, on %6, terminal %7",
        [_relay] call mptest_fnc_relayText, count _radios, _expected, _radios, _frequencies, _states, typeOf _terminal];

    if ( hasInterface ) then {
        ["R02", ["FAIL", "PASS"] select (count _radios == _expected), _text] call mptest_fnc_log;
        // the racks of a tower start on channels 1, 2 and 3; the preset has its own frequencies on the first ones only
        private _channels = _radios apply { [_x] call acre_api_fnc_getRadioChannel };
        private _known = [];
        { if ( _x >= 1 && { _x <= count mptest_presetFrequencies } ) then { _known pushBack [_frequencies select _forEachIndex, mptest_presetFrequencies select (_x - 1)] } } forEach _channels;
        ["R02", ["FAIL", "PASS"] select (_known isNotEqualTo [] && { _known findIf { (_x select 0) != (_x select 1) } == -1 }),
            format ["rack preset | %1: channels %2, frequencies %3, preset mptest from channel 1 on %4", [_relay] call mptest_fnc_relayText, _channels, _frequencies, mptest_presetFrequencies]] call mptest_fnc_log;
    } else {
        // a dedicated server knows the racks, but radio data only exists on machines with a player
        ["R02", "INFO", "server view " + _text] call mptest_fnc_log;
    };
} forEach _relays;

// ---------------------------------------------------------------- B01 babel (clients)
if ( hasInterface ) then {
    private _languages = missionNamespace getVariable ["acre_sys_core_languages", []];
    ["B01", ["FAIL", "PASS"] select (count _languages >= 2), format ["babel languages | %1 defined: %2, I speak %3 (ids %4), speaking %5",
        count _languages, _languages apply { _x select 0 }, missionNamespace getVariable ["mptest_languages", []],
        missionNamespace getVariable ["ACRE_SPOKEN_LANGUAGES", []], call acre_api_fnc_babelGetSpeakingLanguageId]] call mptest_fnc_log;
    ["B01", "INFO", format ["babel feedback | enabled %1, range %2 m, show unknown name %3",
        missionNamespace getVariable ["acrex_babel_feedback_set_enabled", "?"], missionNamespace getVariable ["acrex_babel_feedback_set_range", "?"],
        missionNamespace getVariable ["acrex_babel_feedback_set_showUnknownName", "?"]]] call mptest_fnc_log;
    private _others = ([] call CBA_fnc_players) - [player];
    ["B01", "INFO", format ["voice volume of the others | %1", (_others apply { format ["%1=%2", name _x, _x getVariable ["acrex_babel_feedback_voiceScale", "none"]] }) joinString ", "]] call mptest_fnc_log;
};

// ---------------------------------------------------------------- L01 L02 speaker station (clients)
if ( hasInterface ) then {
    private _station = missionNamespace getVariable ["mptest_station", objNull];
    [{ count ([_station] call acre_api_fnc_getVehicleRacks) >= 2 && { (([_station] call acre_api_fnc_getVehicleRacks) apply { [_x] call acre_api_fnc_getMountedRackRadio }) findIf { _x isEqualTo "" } == -1 } }, (_racksUntil - diag_tickTime) max 1] call _fnc_waitFor;
    private _racks = [_station] call acre_api_fnc_getVehicleRacks;
    private _radios = (_racks apply { [_x] call acre_api_fnc_getMountedRackRadio }) select { _x isNotEqualTo "" };
    ["L01", ["FAIL", "PASS"] select (count _radios == 2), format ["station radios | %1 racks, radios %2, speaker on: %3", count _racks, _radios,
        _radios apply { [_x] call acre_api_fnc_isRadioSpeaker }]] call mptest_fnc_log;
    private _radio117 = _radios select { ([_x] call acre_api_fnc_getBaseRadio) isEqualTo "ACRE_PRC117F" };
    if ( _radio117 isNotEqualTo [] ) then {
        private _set = [_radio117 select 0, true] call acre_api_fnc_setRadioSpeaker;
        ["L02", ["FAIL", "PASS"] select (!_set), format ["PRC-117F no speaker | setRadioSpeaker on %1 returns %2 (expected false)", _radio117 select 0, _set]] call mptest_fnc_log;
    };
};

// ---------------------------------------------------------------- R03 R07 R08 signal (clients)
if ( hasInterface ) then {
    if !( [{ !isNil "mptest_pairs" }, 60] call _fnc_waitFor ) exitWith {
        ["R03", "FAIL", "signal | no test positions from the server (mptest_pairs) within 60 s"] call mptest_fnc_log;
    };
    [] call mptest_fnc_checkSignal;
};

["E01", "INFO", format ["checks done | reason %1, %2 s", _reason, round (diag_tickTime - _start)]] call mptest_fnc_log;
if ( hasInterface ) then { systemChat format ["MP-Test: Checks fertig (%1 s), Ergebnisse im RPT", round (diag_tickTime - _start)] };
mptest_checksRunning = false;
mptest_checksDone = true;
