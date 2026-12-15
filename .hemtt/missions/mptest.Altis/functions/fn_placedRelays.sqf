/*
* Author: Zorn
* The working relays of a class that were added during the mission (Zeus), not the two placed in the editor.
*
* Arguments:
* 0: Class <STRING>
* 1: Highest id of the relays placed in the editor <NUMBER>
*
* Return Value:
* Relays <ARRAY>
*
* Example:
* ["acrex_relay_medium", 1] call mptest_fnc_placedRelays;
*
* Public: No
*/

params ["_class", "_lastId"];

(call acrex_relay_fnc_getRelays) select { (_x get "id") > _lastId && { typeOf (_x get "object") isEqualTo _class } && { alive (_x get "object") } }
