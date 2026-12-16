#include "..\script_component.hpp"

/*
* Author: Zorn
* Map click (MapSingleClick) of the coverage map, depending on the click mode chosen in the diary:
* "tx" sets the transmitter and measures, "rx" sets the receiver and shows the connections, "large" / "medium" place
* a relay, "remove" deletes the nearest relay (within 300 m). After a relay change the map is measured again once the
* relays have their radios, and the connections are calculated again.
* In multiplayer only admins and Zeus place and delete relays (acrex_debug_fnc_coverageCanPlace).
*
* Arguments:
* 0: Selected units <ARRAY> (not used)
* 1: Clicked position <ARRAY>
*
* Return Value:
* None
*
* Example:
* [[], [3000, 5000, 0]] call acrex_debug_fnc_coverageMapClick
*
* Public: No
*/

params ["", "_pos"];
if (GVAR(clickMode) isEqualTo "") exitWith {};
_pos = [_pos select 0, _pos select 1];

// the relays are real objects for everyone; transmitter and receiver only exist on this machine
if (GVAR(clickMode) in ["large", "medium", "remove"] && { !(call FUNC(coverageCanPlace)) }) exitWith {
    hint localize LSTRING(hint_adminOnly);
};

switch (GVAR(clickMode)) do {
    case "tx": {
        GVAR(txPos) = AGLToASL (_pos + [0]);
        [] call FUNC(coverageDiary);
        [] spawn FUNC(coverageMeasure);
        if ((missionNamespace getVariable [QGVAR(rxPos), 0]) isEqualType []) then { [] spawn FUNC(coveragePaths) };
    };
    case "rx": {
        GVAR(rxPos) = AGLToASL (_pos + [0]);
        [] call FUNC(coverageDiary);
        [] spawn FUNC(coveragePaths);
    };
    case "large";
    case "medium": {
        [_pos, format ["acrex_relay_%1", GVAR(clickMode)]] call FUNC(coverageAddRelay);
        [] call FUNC(coverageDraw);
        [] spawn {
            // the new relay gets its rack radios a moment later; until then it would count as not there
            private _until = time + 30;
            waitUntil {
                sleep 0.5;
                time > _until || { (call EFUNC(relay,getRelays)) findIf { (_x get "active") && { ([_x] call EFUNC(relay,getRelayRadios)) isEqualTo [] } } == -1 }
            };
            [] call FUNC(coverageMeasure);
            if ((missionNamespace getVariable [QGVAR(rxPos), 0]) isEqualType []) then { [] call FUNC(coveragePaths) };
        };
    };
    case "remove": {
        private _relays = (call EFUNC(relay,getRelays)) apply { _x get "object" };
        _relays = _relays select { _x distance2D _pos < 300 };
        if (_relays isEqualTo []) exitWith { hint localize LSTRING(hint_noRelay) };
        _relays = [_relays, [], { _x distance2D _pos }, "ASCEND"] call BIS_fnc_sortBy;
        deleteVehicle (_relays select 0);
        [] spawn {
            sleep 0.5;
            [] call FUNC(coverageMeasure);
            if ((missionNamespace getVariable [QGVAR(rxPos), 0]) isEqualType []) then { [] call FUNC(coveragePaths) };
        };
    };
};
