#include "..\script_component.hpp"

/*
* Author: Zorn
* Queues the deletion of every square marker (a slice per frame); recolours still waiting for them are dropped.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call acrex_debug_fnc_coverageClearCells
*
* Public: No
*/

GVAR(queue) = (GVAR(queue) select [GVAR(queueIndex), count GVAR(queue)]) select { (_x select 0) == 0 };
GVAR(queueIndex) = 0;
{ GVAR(queue) pushBack [0, _x] } forEach (GVAR(cellMarkers) select { _x isNotEqualTo "" });
GVAR(cellMarkers) = [];
