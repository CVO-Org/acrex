/*
* Author: Zorn
* What a player does at a Radio Station Rack (addon racks): one step on a client (scheduled, called by
* mptest_fnc_scenarioClient for mptest_fnc_scenarioRacks). "state" is also called on the server.
*
* Arguments:
* 0: "setUp", "state", "holds", "newRadio", "mountAt", "takeAt" or "clear" <STRING>
* 1...: see there
*
* Return Value:
* Depends on the step <ARRAY>
*
* Example:
* ["holds"] call mptest_fnc_racksAct
*
* Public: No
*/

params ["_step", ["_a", objNull], ["_b", objNull], ["_c", objNull], ["_d", objNull]];

// only radios that fit a rack: the AN/PRC-343 stays with the player all the time
private _fnc_holds = { ((items player) apply { toLower _x }) select { "_id_" in _x && { ([_x] call acrex_racks_fnc_getRadioClass) isNotEqualTo "" } } };

switch ( _step ) do {
    // -> [ready, backpack, items]. An empty large backpack whatever the player had, no radio but an AN/PRC-343
    case "setUp": {
        { player removeItem _x } forEach (call _fnc_holds);
        removeBackpackGlobal player;
        player addBackpackGlobal "B_Carryall_mcamo";
        clearAllItemsFromBackpack player;
        if ( items player findIf { (toLower _x) find "acre_prc343" == 0 } == -1 ) then { player addItemToBackpack "ACRE_PRC343" };
        private _end = diag_tickTime + 20;
        waitUntil { uiSleep 0.2; items player findIf { (toLower _x) find "acre_prc343_id_" == 0 } != -1 || { diag_tickTime > _end } };
        [items player findIf { (toLower _x) find "acre_prc343_id_" == 0 } != -1 && { (call _fnc_holds) isEqualTo [] } && { player canAddItemToBackpack "ACRE_PRC117F" }, backpack player, items player]
    };

    // object -> what this machine knows: [slots, ACRE2 racks, radios in them, their power sources, their antennas (clients)]
    case "state": {
        private _state = [];
        isNil {
            private _racks = [_a] call acre_sys_rack_fnc_getVehicleRacks;
            private _radios = _racks apply { toLower ([_x] call acre_sys_rack_fnc_getMountedRadio) };
            private _power = _radios apply {
                private _data = acre_sys_data_radioData getVariable _x;
                if ( isNil "_data" ) then { "unknown" } else { _data getVariable ["powerSource", "BAT"] }
            };
            private _antennas = if ( hasInterface ) then { _radios apply { if ( "_id_" in _x ) then { ([_x] call acre_sys_components_fnc_findAntenna) apply { _x select 0 } } else { [] } } } else { [] };
            _state = [_a getVariable ["acrex_racks_slots", []], +_racks, _radios, _power, _antennas];
        };
        _state
    };

    // -> [IDs of the radios this player carries]
    case "holds": { [call _fnc_holds] };

    // radio class -> [ID of a new one]
    case "newRadio": {
        private _old = call _fnc_holds;
        private _new = [];
        player addItemToBackpack _a;
        private _start = toLower _a + "_id_";
        private _end = diag_tickTime + 20;
        waitUntil { uiSleep 0.1; _new = ((call _fnc_holds) - _old) select { _x find _start == 0 }; _new isNotEqualTo [] || { diag_tickTime > _end } };
        [_new param [0, ""]]
    };

    // object, slot, radio, server time: asks for it at that time, whatever the other player does -> [time]
    case "mountAt": {
        waitUntil { serverTime >= _d };
        isNil { [player, _a, _b, _c] call acrex_racks_fnc_mountRadio };
        [serverTime]
    };
    case "takeAt": {
        waitUntil { serverTime >= _d };
        isNil { [player, _a, _b, _c] call acrex_racks_fnc_takeRadio };
        [serverTime]
    };

    // all radios that fit a rack away
    case "clear": {
        { if ( ([_x] call acrex_racks_fnc_getRadioClass) isNotEqualTo "" ) then { player removeItem _x } } forEach (call _fnc_holds);
        [true]
    };

    default { [] };
}
