#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns all relays whose object still exists. Works on every machine.
* Each relay is a hashmap with the keys of acrex_relay_fnc_addRelay plus "id" and "object".
*
* Arguments:
* None
*
* Return Value:
* Relays <ARRAY of HASHMAPs>
*
* Example:
* call acrex_relay_fnc_getRelays
*
* Public: Yes
*/

(missionNamespace getVariable [QGVAR(relays), []]) select { !isNull (_x get "object") }
