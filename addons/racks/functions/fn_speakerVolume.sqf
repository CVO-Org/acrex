#include "..\script_component.hpp"

/*
* Author: Zorn
* Answers ACRE2 for a radio that plays over the speaker of its rack (acrex_racks_fnc_playSpeakers): the volume of the speaker, with the same
* curve as ACRE2's radios. The radio's own volume stays as it is for later.
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* Volume <NUMBER>
*
* Example:
* ["acre_prc152_id_1", "getVolume"] call acre_sys_data_fnc_dataEvent
*
* Public: No
*/

params ["_radio"];

((GVAR(speakerRadios) getOrDefault [toLower _radio, [objNull, SPEAKER_VOLUME]]) select 1) ^ 3
