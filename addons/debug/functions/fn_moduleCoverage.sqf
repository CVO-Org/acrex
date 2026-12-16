#include "..\script_component.hpp"

/*
* Author: Zorn
* Module function of the coverage map module (acrex_debug_moduleCoverage). Runs on every machine.
* The server places the relays if "Place relays automatically" is set; every player gets the controls in the map's
* diary and, with "Measure at start", a first map from the module's position.
*
* Arguments:
* 0: Module <OBJECT>
* 1: Synchronized units <ARRAY> (not used)
* 2: Activated <BOOL>
*
* Return Value:
* None
*
* Example:
* [_logic, [], true] call acrex_debug_fnc_moduleCoverage
*
* Public: No
*/

params ["_logic", "", ["_activated", true]];
if (!_activated) exitWith {};

[_logic] spawn {
    params ["_logic"];

    if (isServer && { _logic getVariable ["AutoRelays", false] }) then {
        private _sites = [];
        isNil { _sites = [] call FUNC(coverageFindSites) };   // thousands of terrain samples: unscheduled
        { [_x select 1, _x select 0] call FUNC(coverageAddRelay) } forEach _sites;
        diag_log text format ["[acrex_debug] coverage: relays placed %1", _sites];
    };

    if (!hasInterface) exitWith {};
    waitUntil { !isNull player };
    [_logic] call FUNC(coverageInit);

    if !(_logic getVariable ["MeasureAtStart", true]) exitWith {};

    // the relays need their rack radios before their power counts: wait for them (at most 60 s)
    private _until = time + 60;
    waitUntil {
        sleep 1;
        time > _until || { (call EFUNC(relay,getRelays)) findIf { (_x get "active") && { ([_x] call EFUNC(relay,getRelayRadios)) isEqualTo [] } } == -1 }
    };
    GVAR(txPos) = AGLToASL ((getPosATL _logic select [0, 2]) + [0]);
    openMap true;
    [] call FUNC(coverageMeasure);
};
