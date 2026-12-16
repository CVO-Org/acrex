/*
* Author: Zorn
* preInit of the MP test, on every machine:
* - the session id (server; the same for every machine, so the RPTs of one round can be told apart),
* - the ACRE2 preset "mptest" for the AN/PRC-152 and AN/PRC-117F (channel 1 and 2 on the same frequencies),
*   set before any radio exists - the relay racks use it through their 3DEN attribute,
* - the babel languages (en, ru),
* - in the unattended round: the trace of the ACRE2 rack setup (mptest_fnc_rackTrace).
* Runs after the addons' preInit (ACRE2 defines its presets there).
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_preInit;
*
* Public: No
*/

#define FREQUENCY_1 60
#define FREQUENCY_2 62.5

if ( isServer ) then {
    private _utc = systemTimeUTC apply { [str _x, "0" + str _x] select (_x < 10) };
    private _session = format ["S%1%2%3T%4%5%6", _utc select 0, _utc select 1, _utc select 2, _utc select 3, _utc select 4, _utc select 5];
    missionNamespace setVariable ["mptest_session", _session, true];
};

mptest_presetFrequencies = [FREQUENCY_1, FREQUENCY_2];
mptest_presetOk = true;
{
    private _radio = _x;
    private _ok = [_radio, "default", "mptest"] call acre_api_fnc_copyPreset;
    {
        _x params ["_channel", "_frequency", "_label"];
        _ok = _ok && { [_radio, "mptest", _channel, "frequencyTX", _frequency] call acre_api_fnc_setPresetChannelField };
        _ok = _ok && { [_radio, "mptest", _channel, "frequencyRX", _frequency] call acre_api_fnc_setPresetChannelField };
        _ok = _ok && { [_radio, "mptest", _channel, "label", _label] call acre_api_fnc_setPresetChannelField };
    } forEach [
        [1, FREQUENCY_1, "MPT RELAY"],
        [2, FREQUENCY_2, "MPT ZWEI"]
    ];
    _ok = _ok && { [_radio, "mptest"] call acre_api_fnc_setPreset };
    if !( _ok ) then { mptest_presetOk = false };
} forEach ["ACRE_PRC152", "ACRE_PRC117F"];

["en", "English"] call acre_api_fnc_babelAddLanguageType;
["ru", "Russian"] call acre_api_fnc_babelAddLanguageType;

// the first script error on any machine, for the server: mptest_fnc_scenarioRacks ends then
mptest_scriptError = "";
if ( isMultiplayer && { fileExists "scenario.txt" } ) then {
    addMissionEventHandler ["ScriptError", {
        params ["_text", "_file", "_line"];
        if ( mptest_scriptError isNotEqualTo "" ) exitWith {};
        mptest_scriptError = format ["%1: %2, %3 line %4", if ( hasInterface ) then { profileName } else { "server" }, _text, _file, _line];
        if ( !isServer ) then { missionNamespace setVariable ["mptest_scriptError", mptest_scriptError, 2] };
    }];
};

if ( isMultiplayer && { fileExists "scenario.txt" } ) then { call mptest_fnc_rackTrace };
