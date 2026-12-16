#include "..\script_component.hpp"

/*
* Author: Zorn
* Makes ACRE2 play these radios over the speaker of their rack, on this machine, and the other ones of the rack as usual again.
* ACRE2 asks a radio three things: is it on a speaker, where does the sound come from, how loud. Which function answers is in the radio's
* config, and ACRE2 keeps it per radio and question (sys_data fnc_processRadioEvent). Only there, and only while the speaker plays, ours
* stand in. So every other radio is as it was, and so is this one afterwards, also when another mod has its own functions in the config.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Radios that play [[radio ID, volume], ...] <ARRAY>
*
* Return Value:
* None
*
* Example:
* [_case, [["acre_prc152_id_1", 0.6]]] call acrex_racks_fnc_playSpeakers
*
* Public: No
*/

params [["_object", objNull, [objNull]], ["_playing", [], [[]]]];

if (!GVAR(hasSpeakers)) exitWith {};

private _fnc_answer = { // [radio, function or not]
    params ["_radio", "_ours"];
    {
        _x params ["_key", "_function"];
        acre_sys_data_radioEventCache setVariable [format [_key, _radio], [nil, _function] select _ours];
    } forEach [
        ["CfgAcreDataInterface:%1:isExternalAudio", QFUNC(speakerIsOn)],
        ["CfgAcreDataInterface:%1:getVolume", QFUNC(speakerVolume)],
        ["CfgAcrePhysicalInterface:%1:getExternalAudioPosition", QFUNC(speakerPosition)]
    ];
};

private _radios = _playing apply { _x select 0 };
{
    GVAR(speakerRadios) deleteAt _x;
    [_x, false] call _fnc_answer;
} forEach ((keys GVAR(speakerRadios)) select { ((GVAR(speakerRadios) get _x) select 0) isEqualTo _object && { !(_x in _radios) } });

{
    _x params ["_radio", "_volume"];
    GVAR(speakerRadios) set [_radio, [_object, _volume]];
    [_radio, true] call _fnc_answer;
} forEach _playing;

// the list is there, but ACRE2 no longer asks it: once is enough, then no speakers any more on this machine (XEH_preInit)
private _known = _radios select { !isNil { acre_sys_data_radioData getVariable _x } };
if (_known findIf { ([_x, "isExternalAudio"] call acre_sys_data_fnc_dataEvent) isNotEqualTo true } != -1) then {
    GVAR(hasSpeakers) = false;
    WARNING("this version of ACRE2 doesn't use acre_sys_data_radioEventCache as acrex knows it: the built-in speakers of the racks are switched off");
};

// a transmission that is on counts the new volume
acre_sys_core_speaking_cache_valid = false;
