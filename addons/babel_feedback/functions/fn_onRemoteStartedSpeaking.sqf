#include "..\script_component.hpp"

/*
* Author: Zorn
* Handles ACRE's "acre_remoteStartedSpeaking" event: remembers the unit, so its language can be shown above it.
* ACRE stores the speaker's language on the unit before the event fires.
*
* Arguments:
* 0: Speaking unit <OBJECT>
* 1: ACRE speaking type <NUMBER>
* 2: Radio ID <STRING> (radio: the transmitting radio)
*
* Return Value:
* None
*
* Example:
* [_unit, 0, ""] call acrex_babel_feedback_fnc_onRemoteStartedSpeaking;
*
* Public: No
*/

params [ ["_unit", objNull, [objNull]], ["_speakingType", -1, [0]], ["_radioId", "", [""]] ];

if ( isNull _unit || { !(_speakingType in SPEAKING_TYPES_NEARBY) } ) exitWith {};

// -1: speaking right now
_unit setVariable [QGVAR(speakingUntil), -1];
GVAR(speakers) pushBackUnique _unit;

// radio: also listed on the radio HUD, with the own radios that receive it
if (_speakingType == SPEAKING_TYPE_RADIO) then {
    [_unit, _radioId] call FUNC(onRadioTransmission);
};
