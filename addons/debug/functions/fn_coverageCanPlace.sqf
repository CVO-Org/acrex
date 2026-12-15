#include "..\script_component.hpp"

/*
* Author: Zorn
* Checks whether this player may place and delete relays with the coverage map: always in singleplayer and on the
* machine of the host, otherwise logged-in or voted admins and Zeus.
*
* Arguments:
* None
*
* Return Value:
* Allowed <BOOL>
*
* Example:
* call acrex_debug_fnc_coverageCanPlace
*
* Public: No
*/

isServer || { serverCommandAvailable "#kick" } || { !isNull getAssignedCuratorLogic player }
