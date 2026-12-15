#define COMPONENT babel_feedback


// This is being used for the Addon's Name and can be "My Addon Template Framework"
#define COMPONENT_BEAUTIFIED Babel Feedback


#include "\zrn\acrex\addons\main\script_mod.hpp"
#include "\zrn\acrex\addons\main\script_macros.hpp"


// ACRE2 babel variables (sys_core)
#define ACRE_LANGUAGES          "acre_sys_core_languages"
#define ACRE_UNIT_LANGUAGE_ID   "acre_sys_core_languageId"

// ACRE2 voice volume (api) - selectable voice curve scale, 0.1 (whisper) to 1.3 (shout)
#define ACRE_VOICE_SCALE        "acre_api_selectableCurveScale"
#define VOICE_SCALE_NORMAL      0.7

// how often the own voice volume is checked and published, in seconds
#define VOICE_SCALE_INTERVAL    1

// ACRE2 speaking types (acre main script_macros.hpp)
#define SPEAKING_TYPE_DIRECT    0
#define SPEAKING_TYPE_RADIO     1
#define SPEAKING_TYPE_INTERCOM  3

// speaking types that make a voice audible near the speaker
#define SPEAKING_TYPES_NEARBY   [SPEAKING_TYPE_DIRECT, SPEAKING_TYPE_RADIO, SPEAKING_TYPE_INTERCOM]

// how the icon fades out with distance (setting fadeMode)
#define FADE_MODE_ALPHA         0
#define FADE_MODE_SIZE          1
#define FADE_MODE_BOTH          2

// radio HUD: most lines at once, fallback picture for a radio without one
#define RADIO_HUD_MAX           8
// radio HUD backdrop: dark band with a soft fade (texture), opacity at its darkest
#define ICON_BACKDROP           QPATHTOF(data\backdrop_ca.paa)
#define RADIO_HUD_BACKDROP_ALPHA 0.6
#define RADIO_HUD_ICON          "\a3\ui_f\data\IGUI\Cfg\simpleTasks\types\radio_ca.paa"

// own-language reminder: ACRE's language hint box (acre_sys_core_fnc_cycleLanguage uses this id and line)
#define ACRE_LANGUAGE_HINT_ID   "acre_cycleLanguage"
#define ACRE_LANGUAGE_HINT_LINE "Now speaking"

// ACRE's voice volume range: whisper and shout (normal: VOICE_SCALE_NORMAL)
#define VOICE_SCALE_WHISPER     0.1
#define VOICE_SCALE_SHOUT       1.3

// default colors, sand tones of the ACRE2 logo - base: known bubble, text, highlight, lit headset ear;
// contrast: unknown bubble, text on the known bubble, unlit ear. Fully opaque - the visibility settings set the transparency
#define COLOR_SAND_LIGHT        [0.965, 0.875, 0.549, 1]
#define COLOR_SAND_DARK         [0.235, 0.212, 0.114, 1]

#define ICON_BUBBLE             QPATHTOF(data\bubble_ca.paa)
// radio HUD headset: whole headset, halves with a soft edge for the ear the radio plays on, dark outline
#define ICON_HEADSET            QPATHTOF(data\headset_ca.paa)
#define ICON_HEADSET_LEFT       QPATHTOF(data\headset_left_ca.paa)
#define ICON_HEADSET_RIGHT      QPATHTOF(data\headset_right_ca.paa)
#define ICON_HEADSET_OUTLINE    QPATHTOF(data\headset_outline_ca.paa)

#define ICON_TEXT_FONT          "RobotoCondensedBold"
