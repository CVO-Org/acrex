#include "..\script_component.hpp"

/*
* Author: Zorn
* Answers ACRE2 for a radio that plays over the speaker of its rack (acrex_racks_fnc_playSpeakers): where the sound comes from, the
* memory point named in the config (acrex_racks_speaker), or the object when its model has none.
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* Position ASL <ARRAY>
*
* Example:
* ["acre_prc152_id_1", "getExternalAudioPosition"] call acre_sys_data_fnc_physicalEvent
*
* Public: No
*/

params ["_radio"];

private _object = (GVAR(speakerRadios) getOrDefault [toLower _radio, [objNull]]) select 0;
if (isNull _object) exitWith { [0, 0, 0] };

private _point = _object selectionPosition [_object getVariable [QGVAR(speakerPoint), ""], "Memory"];
if (_point isEqualTo [0, 0, 0]) exitWith { getPosWorld _object };
_object modelToWorldVisualWorld _point
