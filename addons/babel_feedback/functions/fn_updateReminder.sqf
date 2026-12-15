#include "..\script_component.hpp"

/*
* Author: Zorn
* Own-language reminder: while you speak a language other than your first one (ACRE's default),
* ACRE's own "Now speaking" hint box (lower left) is shown highlighted - reminder colour and an extra line.
* It uses the box of ACRE's language cycling (same id), so there is only ever one language box.
* When you stop, the box goes back to ACRE's look: kept if ACRE's "persistent language hint" setting
* keeps it, hidden otherwise.
* Runs every frame: cycling the language while speaking raises no event.
* Only acts when the highlight turns on, off or changes language - otherwise ACRE's box is left alone.
*
* Arguments:
* None
*
* Return Value:
* Highlighted <BOOL>
*
* Example:
* [{ call acrex_babel_feedback_fnc_updateReminder }, 0] call CBA_fnc_addPerFrameHandler;
*
* Public: No
*/

if (isNil "acre_sys_list_fnc_displayHint") exitWith { false };

private _spoken     = missionNamespace getVariable ["ACRE_SPOKEN_LANGUAGES", []];
private _languageId = [-1, call acre_api_fnc_babelGetSpeakingLanguageId] select (_spoken isNotEqualTo []);
private _isFirst    = _spoken isEqualTo [] || { _languageId == (_spoken select 0) };

private _highlight = SET(reminder)
    && { GVAR(selfSpeaking) }
    && { count _spoken > 1 }
    && { !_isFirst }
    && { alive (missionNamespace getVariable ["acre_player", player]) };

private _state = [_highlight, _languageId, SET(colorBase)];
private _last  = GVAR(reminderState);
if (_state isEqualTo _last) exitWith { _highlight };
GVAR(reminderState) = _state;

private _wasHighlighted = _last param [0, false];
if (!_highlight && { !_wasHighlighted }) exitWith { false };

private _languageName = ((missionNamespace getVariable [ACRE_LANGUAGES, []]) param [_languageId, ["", "?"]]) select 1;

if (_highlight) exitWith {
    [ACRE_LANGUAGE_HINT_ID, _languageName, ACRE_LANGUAGE_HINT_LINE, "", -1, SET(colorBase)] call acre_sys_list_fnc_displayHint;
    true
};

// highlight off - give the box back to ACRE
private _acreColor = missionNamespace getVariable ["acre_sys_list_LanguageColor", [1, 0.29, 0.16, 1]];
private _persist   = missionNamespace getVariable ["acre_sys_list_LanguageHintPersist", true];

switch (true) do {
    // still away from the first language and ACRE keeps its box
    case (!_isFirst && { _persist } && { count _spoken > 1 }): {
        [ACRE_LANGUAGE_HINT_ID, _languageName, ACRE_LANGUAGE_HINT_LINE, "", -1, _acreColor] call acre_sys_list_fnc_displayHint;
    };
    // cycled back to the first language while speaking: ACRE's short hint
    case (_languageId != (_last param [1, -1])): {
        [ACRE_LANGUAGE_HINT_ID, _languageName, ACRE_LANGUAGE_HINT_LINE, "", 1, _acreColor] call acre_sys_list_fnc_displayHint;
    };
    default {
        [ACRE_LANGUAGE_HINT_ID] call acre_sys_list_fnc_hideHint;
    };
};

false
