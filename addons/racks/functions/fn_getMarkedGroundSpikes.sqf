#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the ground spikes around a Radio Station Rack that are marked as used by a radio, whatever the radio itself says.
* Also destroyed ones. Used to find ground spikes left over from a connection that got lost.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Radio ID <STRING>
*
* Return Value:
* Ground spikes <ARRAY of OBJECT>
*
* Example:
* [_object, "acre_prc152_id_1"] call acrex_racks_fnc_getMarkedGroundSpikes
*
* Public: No
*/

params [["_object", objNull, [objNull]], ["_radio", "", [""]]];

if (isNull _object || { _radio isEqualTo "" }) exitWith { [] };

(nearestObjects [_object, ["vhf30108Item", "vhf30108spike"], 2 * CONNECT_DISTANCE]) select {
    (_x getVariable ["acre_sys_gsa_connectedRadio", ""]) == _radio
}
