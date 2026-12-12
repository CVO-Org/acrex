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


// ACRE's voice volume range: whisper and shout (normal: VOICE_SCALE_NORMAL)
#define VOICE_SCALE_WHISPER     0.1
#define VOICE_SCALE_SHOUT       1.3

// default colors, sand tones of the ACRE2 logo: known = light bubble, unknown = dark bubble
// fully opaque - the visibility settings set the transparency
#define COLOR_SAND_LIGHT        [0.965, 0.875, 0.549, 1]
#define COLOR_SAND_DARK         [0.235, 0.212, 0.114, 1]
#define COLOR_TEXT_DARK         [0.18, 0.17, 0.125, 1]
#define COLOR_TEXT_LIGHT        [0.965, 0.875, 0.549, 1]

#define ICON_BUBBLE             QPATHTOF(data\bubble_ca.paa)
#define ICON_TEXT_FONT          "RobotoCondensedBold"
