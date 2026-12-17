/*
* Author: Zorn
* Suite: coverage map of the debug addon (module acrex_debug_moduleCoverage).
* Config of the module and its marker colours, the controls (settings steps, diary), a measurement without and with a
* relay, the map click (transmitter, remove relay) and clearing the map. Small grids around the player on VR.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["debugCoverage"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

[
    ["Config: module, category, marker colours, functions", {
        private _cfg = configFile >> "CfgVehicles" >> "acrex_debug_moduleCoverage";
        ["module exists", isClass _cfg] call autotest_fnc_check;
        ["module is a Module_F", "Module_F" in ([_cfg, true] call BIS_fnc_returnParents)] call autotest_fnc_check;
        ["scope / function", [getNumber (_cfg >> "scope"), getText (_cfg >> "function")], [2, "acrex_debug_fnc_moduleCoverage"]] call autotest_fnc_checkEqual;
        ["category exists", isClass (configFile >> "CfgFactionClasses" >> getText (_cfg >> "category"))] call autotest_fnc_check;
        ["attributes", ["CellSize", "Radius", "Radio", "MeasureAtStart", "AutoRelays"] select { !isClass (_cfg >> "Attributes" >> _x) }, []] call autotest_fnc_checkEqual;
        ["listed in CfgPatches units[]", "acrex_debug_moduleCoverage" in getArray (configFile >> "CfgPatches" >> "acrex_debug" >> "units")] call autotest_fnc_check;

        private _colors = [];
        for "_i" from 0 to 10 do { _colors pushBack format ["acrex_debug_q%1", _i] };
        for "_i" from 1 to 5 do { _colors pushBack format ["acrex_debug_g%1", _i] };
        ["16 marker colours with 4 colour values", _colors select { count getArray (configFile >> "CfgMarkerColors" >> _x >> "color") != 4 }, []] call autotest_fnc_checkEqual;

        private _functions = ["moduleCoverage", "coverageInit", "coverageMeasure", "coverageDiary", "coverageChange", "coverageClear", "coverageDraw", "coverageDrawCell", "coverageMapClick", "coverageAddRelay", "coverageFindSites", "coverageExport"];
        ["functions defined", _functions select { isNil format ["acrex_debug_fnc_%1", _x] }, []] call autotest_fnc_checkEqual;
    }],

    ["Controls: init, diary, settings steps", {
        call autotest_relay_fnc_reset;
        [objNull] call acrex_debug_fnc_coverageInit;
        ["init done", !isNil "acrex_debug_initDone"] call autotest_fnc_check;
        ["diary subject", player diarySubjectExists "acrex_debug_coverage"] call autotest_fnc_check;
        ["defaults: grid 100, range 3000, PRC-152 5 W", [acrex_debug_cellSize, acrex_debug_radius, acrex_debug_radioIndex, acrex_debug_power], [100, 3000, 2, 5000]] call autotest_fnc_checkEqual;

        ["radio table: sensitivity and antenna from ACRE2's config", acrex_debug_radios apply { _x select [1, 3] }, [
            [-110, -50, "ACRE_2HALFINCH_UHF_TNC"], [-116, -50, "ACRE_100CM_VHF_TNC"], [-118, -50, "ACRE_100CM_VHF_TNC"], [-118, -50, "ACRE_123CM_VHF_TNC"]
        ]] call autotest_fnc_checkEqual;

        ["cell", 1] call acrex_debug_fnc_coverageChange;
        ["grid + : 150", acrex_debug_cellSize, 150] call autotest_fnc_checkEqual;
        for "_i" from 1 to 20 do { ["cell", -1] call acrex_debug_fnc_coverageChange };
        ["grid - stops at 25", acrex_debug_cellSize, 25] call autotest_fnc_checkEqual;
        for "_i" from 1 to 20 do { ["radius", 1] call acrex_debug_fnc_coverageChange };
        ["range + ends at 0 (whole map)", acrex_debug_radius, 0] call autotest_fnc_checkEqual;
        ["radius", -1] call acrex_debug_fnc_coverageChange;
        ["range - from the whole map: 12000", acrex_debug_radius, 12000] call autotest_fnc_checkEqual;
        ["radio", -2] call acrex_debug_fnc_coverageChange;
        ["radio - - : PRC-343 with 100 mW", [acrex_debug_radioIndex, acrex_debug_power], [0, 100]] call autotest_fnc_checkEqual;
        ["radio", 2] call acrex_debug_fnc_coverageChange;
        ["power", 1] call acrex_debug_fnc_coverageChange;
        ["power + from 5 W: 10 W", acrex_debug_power, 10000] call autotest_fnc_checkEqual;
        ["power", -1] call acrex_debug_fnc_coverageChange;
        ["height", 1] call acrex_debug_fnc_coverageChange;
        ["height + from 1.5 m: 3 m", acrex_debug_height, 3] call autotest_fnc_checkEqual;
        ["height", -1] call acrex_debug_fnc_coverageChange;
        ["layer", "gain"] call acrex_debug_fnc_coverageChange;
        ["layer", acrex_debug_layer, "gain"] call autotest_fnc_checkEqual;
        ["layer", "relay"] call acrex_debug_fnc_coverageChange;
        hintSilent "";
    }],

    ["Measurement without relays: every land square, colours by quality", {
        params ["_ctx"];
        acrex_debug_cellSize = 100;
        acrex_debug_radius = 300;
        // the middle of VR: a full circle of squares (the player stands near the edge)
        private _tx = AGLToASL [worldSize / 2, worldSize / 2, 0];
        [_tx] call acrex_debug_fnc_coverageMeasure;
        private _done = [{ !acrex_debug_busy }, 60] call autotest_fnc_waitFor;
        ["finished within 60 s", _done] call autotest_fnc_check;
        if (!_done) exitWith { autotest_endSuite = "the first small map wasn't finished within 60 s" };

        private _results = acrex_debug_results;
        [format ["%1 squares", count _results]] call autotest_fnc_log;
        ["squares measured", count _results > 20, count _results] call autotest_fnc_check;
        ["every square within the range", _results select { [_x select 0, _x select 1] distance2D _tx > 300 }, []] call autotest_fnc_checkEqual;
        ["qualities in 0..1", _results select { (_x select 2) < 0 || { (_x select 2) > 1 } }, []] call autotest_fnc_checkEqual;
        ["no relay: with relays = direct", _results select { (_x select 3) != (_x select 2) || { (_x select 4) != -1 } }, []] call autotest_fnc_checkEqual;
        ["5 W near the transmitter: signal in every square", _results select { (_x select 2) < 0.01 }, []] call autotest_fnc_checkEqual;

        private _cells = acrex_debug_cellMarkers;
        ["one marker per square", count _cells, count _results] call autotest_fnc_checkEqual;
        ["every square marker on the map", _cells select { markerShape _x != "RECTANGLE" }, []] call autotest_fnc_checkEqual;
        ["marker colours from the quality steps", _cells select { !("acrex_debug_q" in markerColor _x) }, []] call autotest_fnc_checkEqual;
        ["transmitter marker", markerType "acrex_debug_tx", "mil_triangle"] call autotest_fnc_checkEqual;
        _ctx set ["tx", _tx];
    }, 90],

    ["Measurement with a relay: leg 1 counted, gain layer", {
        params ["_ctx"];
        private _tx = _ctx get "tx";
        private _relay = [(_tx getPos [800, 90]) select [0, 2], "acrex_relay_medium"] call acrex_debug_fnc_coverageAddRelay;
        _ctx set ["relay", _relay];
        private _ready = [{ (call acrex_relay_fnc_getRelays) findIf { (_x get "object") isEqualTo _this && { ([_x] call acrex_relay_fnc_getRelayRadios) isNotEqualTo [] } } > -1 }, 60, _relay] call autotest_fnc_waitFor;
        ["relay with its rack radio within 60 s", _ready] call autotest_fnc_check;
        if (!_ready) exitWith { autotest_endSuite = "a tower didn't get its radio within 60 s" };

        [_tx] call acrex_debug_fnc_coverageMeasure;
        [{ !acrex_debug_busy }, 60] call autotest_fnc_waitFor;
        ["one relay in the measurement", count acrex_debug_relayData, 1] call autotest_fnc_checkEqual;
        ["leg 1 (800 m, 5 W) has signal", (acrex_debug_px1 param [0, 0]) > 0.01, acrex_debug_px1] call autotest_fnc_check;
        ["with relays never below direct", acrex_debug_results select { (_x select 3) < (_x select 2) }, []] call autotest_fnc_checkEqual;
        ["relay marker", acrex_debug_staticMarkers select { markerType _x == "loc_Transmitter" } apply { markerType _x }, ["loc_Transmitter"]] call autotest_fnc_checkEqual;

        // in one frame: the queue starts working on it in the next one
        private _queued = -1;
        isNil {
            ["layer", "gain"] call acrex_debug_fnc_coverageChange;
            _queued = count acrex_debug_queue;
        };
        ["layer change goes through the queue", _queued, count acrex_debug_results] call autotest_fnc_checkEqual;
        private _drained = [{ acrex_debug_queue isEqualTo [] }, 10] call autotest_fnc_waitFor;
        ["queue worked off within 10 s", _drained] call autotest_fnc_check;
        private _shown = acrex_debug_cellMarkers select { markerAlpha _x > 0 };
        ["gain layer: blue steps only", _shown select { !("acrex_debug_g" in markerColor _x) }, []] call autotest_fnc_checkEqual;
        ["layer", "relay"] call acrex_debug_fnc_coverageChange;
        hintSilent "";
    }, 120],

    ["Map click: set the transmitter, remove the relay", {
        params ["_ctx"];
        private _tx = _ctx get "tx";
        private _new = _tx vectorAdd [150, 150, 0];
        ["click", "tx"] call acrex_debug_fnc_coverageChange;
        [[], [_new select 0, _new select 1, 0]] call acrex_debug_fnc_coverageMapClick;
        private _moved = [{ !acrex_debug_busy && { (acrex_debug_txPos distance2D (_this)) < 1 } && { acrex_debug_results isNotEqualTo [] } }, 60, _new] call autotest_fnc_waitFor;
        ["transmitter moved and measured", _moved, acrex_debug_txPos] call autotest_fnc_check;
        ["transmitter marker at the click", (getMarkerPos "acrex_debug_tx") distance2D _new < 1] call autotest_fnc_check;

        private _relay = _ctx get "relay";
        ["click", "remove"] call acrex_debug_fnc_coverageChange;
        [[], getPosATL _relay vectorAdd [50, 0, 0]] call acrex_debug_fnc_coverageMapClick;
        private _gone = [{ isNull _this && { !acrex_debug_busy } }, 30, _relay] call autotest_fnc_waitFor;
        ["relay removed by click", _gone] call autotest_fnc_check;
        ["click", ""] call acrex_debug_fnc_coverageChange;
        ["click mode off", acrex_debug_clickMode, ""] call autotest_fnc_checkEqual;
        hintSilent "";
    }, 120],

    ["Clear the map", {
        [{ !acrex_debug_busy }, 60] call autotest_fnc_waitFor;
        [] call acrex_debug_fnc_coverageClear;
        [{ acrex_debug_queue isEqualTo [] }, 10] call autotest_fnc_waitFor;
        ["no markers left", acrex_debug_cellMarkers + acrex_debug_staticMarkers, []] call autotest_fnc_checkEqual;
        ["no results left", acrex_debug_results, []] call autotest_fnc_checkEqual;
        ["no coverage marker on the map", allMapMarkers select { "acrex_debug_" in _x }, []] call autotest_fnc_checkEqual;
    }],

    ["Module start: measures from the module's position", {
        // the module function hands its own arguments on: the transmitter must still be a position (an object once)
        private _pos = AGLToASL [worldSize / 2 + 500, worldSize / 2, 0];
        private _logic = (createGroup [sideLogic, true]) createUnit ["acrex_debug_moduleCoverage", ASLToAGL _pos, [], 0, "CAN_COLLIDE"];
        _logic setVariable ["CellSize", 100];
        _logic setVariable ["Radius", 300];
        _logic setVariable ["MeasureAtStart", true];
        [_logic, [], true] call acrex_debug_fnc_moduleCoverage;
        private _done = [{ !acrex_debug_busy && { acrex_debug_results isNotEqualTo [] } }, 90] call autotest_fnc_waitFor;
        ["first map within 90 s", _done] call autotest_fnc_check;
        ["transmitter is a position", acrex_debug_txPos isEqualType [], acrex_debug_txPos] call autotest_fnc_check;
        ["transmitter at the module", (acrex_debug_txPos isEqualType []) && { acrex_debug_txPos distance2D _pos < 1 }] call autotest_fnc_check;
        ["settings from the module", [acrex_debug_cellSize, acrex_debug_radius], [100, 300]] call autotest_fnc_checkEqual;
        openMap false;
        [] call acrex_debug_fnc_coverageClear;
        deleteVehicle _logic;
        hintSilent "";
    }, 120],

    ["Large map: deleting goes a slice per frame", {
        // 25 m within 1500 m: about 11000 squares
        acrex_debug_cellSize = 25;
        acrex_debug_radius = 1500;
        [AGLToASL [worldSize / 2, worldSize / 2, 0]] call acrex_debug_fnc_coverageMeasure;
        private _done = [{ !acrex_debug_busy }, 120] call autotest_fnc_waitFor;
        ["measured within 120 s", _done, count acrex_debug_results] call autotest_fnc_check;
        private _n = count acrex_debug_cellMarkers;
        [format ["%1 squares", _n]] call autotest_fnc_log;

        private _frame = diag_frameNo;
        [] call acrex_debug_fnc_coverageClear;
        ["clear returns with the deletions queued", count acrex_debug_queue, _n] call autotest_fnc_checkEqual;
        private _drained = [{ acrex_debug_queue isEqualTo [] }, 30] call autotest_fnc_waitFor;
        private _frames = diag_frameNo - _frame;
        [format ["%1 markers deleted over %2 frames", _n, _frames]] call autotest_fnc_log;
        ["queue worked off within 30 s", _drained] call autotest_fnc_check;
        ["spread over several frames", _frames >= floor (_n / 300), _frames] call autotest_fnc_check;
        ["no square marker left", allMapMarkers select { "acrex_debug_c" in _x }, []] call autotest_fnc_checkEqual;
        hintSilent "";
    }, 180],

    ["Connections transmitter > receiver: direct, one relay, chains", {
        params ["_ctx"];
        private _center = [worldSize / 2, worldSize / 2, 0];
        private _relays = [
            [[(_center select 0) + 1000, (_center select 1) + 400], "acrex_relay_large"] call acrex_debug_fnc_coverageAddRelay,
            [[(_center select 0) + 2000, (_center select 1) - 400], "acrex_relay_medium"] call acrex_debug_fnc_coverageAddRelay
        ];
        private _ready = [{ (call acrex_relay_fnc_getRelays) select { (_x get "object") in _this && { ([_x] call acrex_relay_fnc_getRelayRadios) isNotEqualTo [] } } isNotEqualTo [] && { count ((call acrex_relay_fnc_getRelays) select { (_x get "object") in _this && { ([_x] call acrex_relay_fnc_getRelayRadios) isNotEqualTo [] } }) == 2 } }, 60, _relays] call autotest_fnc_waitFor;
        ["two relays with radios within 60 s", _ready] call autotest_fnc_check;
        private _count = count ((call acrex_relay_fnc_getRelays) select { ([_x] call acrex_relay_fnc_getRelayRadios) isNotEqualTo [] && { _x get "active" } });
        [format ["%1 usable relays", _count]] call autotest_fnc_log;

        acrex_debug_txPos = AGLToASL _center;
        acrex_debug_rxPos = AGLToASL (_center vectorAdd [3000, 0, 0]);
        private _run = missionNamespace getVariable ["acrex_debug_pathRun", 0];
        [] call acrex_debug_fnc_coveragePaths;
        private _done = [{ (missionNamespace getVariable ["acrex_debug_pathRun", 0]) > _this && { acrex_debug_paths isNotEqualTo [] } && { count acrex_debug_pathMarkers > 0 } }, 30, _run] call autotest_fnc_waitFor;
        ["connections within 30 s", _done] call autotest_fnc_check;

        private _paths = acrex_debug_paths;
        {
            _x params ["_q", "_hops", "_legs", "", "_kind", "_used"];
            [format ["#%1 %2 %3 legs %4 kind %5%6", _forEachIndex + 1, _q toFixed 2, _hops, _legs apply { _x toFixed 2 }, _kind, ["", " USED"] select _used]] call autotest_fnc_log;
        } forEach _paths;
        // n relays: 1 direct + n single + n (n - 1) pairs. With two relays there's nothing longer
        ["connections: direct, one per relay, chains", count _paths, 1 + _count + _count * (_count - 1)] call autotest_fnc_checkEqual;
        ["one direct", { (_x select 4) == 0 } count _paths, 1] call autotest_fnc_checkEqual;
        private _unsorted = [];
        for "_k" from 1 to count _paths - 1 do { if ((_paths select _k select 0) > (_paths select (_k - 1) select 0)) then { _unsorted pushBack _k } };
        ["sorted best first", _unsorted, []] call autotest_fnc_checkEqual;
        ["a connection's quality is its weakest leg with the loss per relay", _paths select { private _min = selectMin (_x select 2); abs ((_x select 0) - ([_min, [_min, _x select 4] call acrex_relay_fnc_applyLoss] select (_min > 0))) > 0.0001 }, []] call autotest_fnc_checkEqual;
        private _used = _paths select { _x select 5 };
        ["exactly one used", count _used, 1] call autotest_fnc_checkEqual;
        private _max = round acrex_relay_set_maxRelays;
        [format ["the used one has at most as many relays as allowed (%1)", _max], (_used param [0, [0, [], [], [], 9]]) select 4 <= _max] call autotest_fnc_check;
        // no relay when the direct signal is good, as in acrex_relay_fnc_getSignal
        private _direct = ((_paths select { (_x select 4) == 0 }) param [0, [0]]) select 0;
        private _wanted = if (_direct >= (0.99 min ([1, 1] call acrex_relay_fnc_applyLoss))) then { _direct } else { selectMax (_paths select { (_x select 4) <= _max } apply { _x select 0 }) };
        ["the used one is the best of those, or a good direct one", (_used param [0, [0]]) select 0, _wanted] call autotest_fnc_checkEqual;
        ["lines on the map", acrex_debug_pathMarkers select { markerShape _x == "POLYLINE" } isNotEqualTo [] || { (_paths select 0 select 0) < 0.01 }] call autotest_fnc_check;
        ["receiver marker", markerType "acrex_debug_rx", "mil_end"] call autotest_fnc_checkEqual;
        ["diary record of the connections", !isNil "acrex_debug_pathRecord"] call autotest_fnc_check;

        [] call acrex_debug_fnc_coverageClear;
        ["connections cleared", acrex_debug_pathMarkers, []] call autotest_fnc_checkEqual;
        { deleteVehicle _x } forEach _relays;
        acrex_debug_rxPos = nil;
        hintSilent "";
    }, 120],

    ["An answer that never came is unknown, not no signal", {
        // one square per case, the answers set by hand: -100 dBm is quality 1, -120 dBm quality 0. Without the loss per relay
        private _loss = acrex_relay_set_loss;
        ["acrex_relay_set_loss", 0, 0, "server"] call CBA_settings_fnc_set;
        [{ acrex_relay_set_loss == 0 }, 5] call autotest_fnc_waitFor;
        [{ !acrex_debug_busy }, 60] call autotest_fnc_waitFor;
        [] call acrex_debug_fnc_coverageClear;
        acrex_debug_run = acrex_debug_run + 1;
        acrex_debug_measuredCell = 100;
        acrex_debug_sens = [-120, -100];
        private _cases = [
            // text, direct dBm, quality of leg 1, leg 2 dBm (nil: no answer), expected direct, with relays, relay, colour with relays
            ["all answered", -110, 1, -105, 0.5, 0.75, 0, "acrex_debug_q8"],
            ["answered without signal", -999, 1, -999, 0, 0, -1, "acrex_debug_q0"],
            ["direct missing", nil, 1, -105, -1, -1, -1, "acrex_debug_unknown"],
            ["direct missing, the relay is at its best", nil, 1, -100, -1, 1, 0, "acrex_debug_q10"],
            ["leg 2 missing", -110, 1, nil, 0.5, -1, -1, "acrex_debug_unknown"],
            ["leg 2 missing, leg 1 too weak to beat direct", -110, 0.3, nil, 0.5, 0.5, -1, "acrex_debug_q6"],
            ["leg 1 missing", -110, -1, -105, 0.5, -1, -1, "acrex_debug_unknown"]
        ];
        acrex_debug_relayData = [[[0, 0, 0], "", 5000, true, "test"]];
        acrex_debug_cells = _cases apply { [worldSize / 2, worldSize / 2, 0] };
        private _layer = acrex_debug_layer;
        acrex_debug_layer = "relay";
        {
            _x params ["_text", "_direct", "_leg1", "_leg2", "_wantDirect", "_wantRelay", "_wantVia", "_wantColor"];
            acrex_debug_answers = createHashMap;
            if (!isNil "_direct") then { acrex_debug_answers set [["d", _forEachIndex], _direct] };
            if (!isNil "_leg2") then { acrex_debug_answers set [["r", 0, _forEachIndex], _leg2] };
            acrex_debug_px1 = [_leg1];
            [_forEachIndex] call acrex_debug_fnc_coverageFinishCell;
            private _result = acrex_debug_results param [_forEachIndex, []];
            [_text, _result select [2, 3], [_wantDirect, _wantRelay, _wantVia]] call autotest_fnc_checkEqual;
            [_text + ": colour", markerColor (acrex_debug_cellMarkers param [_forEachIndex, ""]), _wantColor] call autotest_fnc_checkEqual;
        } forEach _cases;

        acrex_debug_layer = "gain";
        [[[0, 0, 0.5, -1, -1]] call acrex_debug_fnc_coverageCellColor] params ["_gain"];
        ["gain layer: unknown", _gain select 0, "acrex_debug_unknown"] call autotest_fnc_checkEqual;
        ["the colour exists", isClass (configFile >> "CfgMarkerColors" >> "acrex_debug_unknown")] call autotest_fnc_check;
        acrex_debug_layer = _layer;
        ["acrex_relay_set_loss", _loss, 0, "server"] call CBA_settings_fnc_set;
        [] call acrex_debug_fnc_coverageClear;
        [{ acrex_debug_queue isEqualTo [] }, 10] call autotest_fnc_waitFor;
    }, 90],

    ["A Tuned relay counts only on the frequency its radio is set to", {
        [{ !acrex_debug_busy }, 60] call autotest_fnc_waitFor;
        acrex_debug_cellSize = 100;
        acrex_debug_radius = 300;
        private _tx = AGLToASL [worldSize / 2, worldSize / 2, 0];
        private _object = [(_tx getPos [800, 90]) select [0, 2], "acrex_relay_medium"] call acrex_debug_fnc_coverageAddRelay;
        private _ready = [{ count ((_this getVariable ["acrex_relay_rackObject", objNull]) getVariable ["acrex_relay_channelsDone", []]) == 1 }, 60, _object] call autotest_fnc_waitFor;
        ["relay with its radio on its channel within 60 s", _ready] call autotest_fnc_check;
        if (!_ready) exitWith { deleteVehicle _object };
        uiSleep 1.2;
        private _index = (call acrex_relay_fnc_getRelays) findIf { (_x get "object") isEqualTo _object };
        private _radio = ([(call acrex_relay_fnc_getRelays) select _index] call acrex_relay_fnc_getRelayRadios) param [0, ""];
        [_object, [["mode", "tuned"]]] call acrex_relay_fnc_updateRelay;

        {
            _x params ["_channel", "_counts"];
            [_radio, _channel] call acre_api_fnc_setRadioChannel;
            uiSleep 0.6;
            [_tx] call acrex_debug_fnc_coverageMeasure;
            [{ !acrex_debug_busy }, 60] call autotest_fnc_waitFor;
            hintSilent "";
            (acrex_debug_relayData param [_index, []]) params ["", "", "", ["_usable", false], ["_used", "?"]];
            [format ["channel %1: the relay counts", _channel], [_usable, _used], [_counts, ["", _radio] select _counts]] call autotest_fnc_checkEqual;
            if (!_counts) then {
                [format ["channel %1: no square over it", _channel], acrex_debug_results select { (_x select 4) == _index }, []] call autotest_fnc_checkEqual;
            };
        } forEach [[1, true], [5, false]];

        private _run = missionNamespace getVariable ["acrex_debug_pathRun", 0];
        acrex_debug_txPos = _tx;
        acrex_debug_rxPos = _tx vectorAdd [1500, 0, 0];
        [] call acrex_debug_fnc_coveragePaths;
        private _done = [{ acrex_debug_pathRun > _this && { acrex_debug_paths isNotEqualTo [] } }, 30, _run] call autotest_fnc_waitFor;
        ["connections: only the direct one", [_done, acrex_debug_paths apply { _x select 4 }], [true, [0]]] call autotest_fnc_checkEqual;

        [] call acrex_debug_fnc_coverageClear;
        deleteVehicle _object;
        acrex_debug_rxPos = nil;
        hintSilent "";
    }, 180]
]
