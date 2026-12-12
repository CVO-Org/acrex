#include "..\script_component.hpp"

if !(hasInterface) exitWith {};

// remote units that speak or spoke a moment ago
GVAR(speakers) = [];

// icon layout - variables instead of macros, so they can be tuned live in the debug console
GVAR(iconHeight)    = 0.45;     // metres above the head
GVAR(textSize)      = 0.03;     // per icon size unit
GVAR(textOffsetY)   = -0.026;   // per icon size unit, negative = up

[ "acre_remoteStartedSpeaking", { _this call FUNC(onRemoteStartedSpeaking) } ] call CBA_fnc_addEventHandler;
[ "acre_remoteStoppedSpeaking", { _this call FUNC(onRemoteStoppedSpeaking) } ] call CBA_fnc_addEventHandler;

addMissionEventHandler [ "Draw3D", { call FUNC(draw) } ];

// share the own voice volume, the icon fades by the speaker's volume
[ { call FUNC(publishVoiceScale) }, VOICE_SCALE_INTERVAL ] call CBA_fnc_addPerFrameHandler;
