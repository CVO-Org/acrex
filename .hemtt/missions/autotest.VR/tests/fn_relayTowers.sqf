/*
* Author: Zorn
* Suite: connector boxes on radio towers (addon relay_towers), with placed towers: finding them, the place of the box, the antenna at the
* top for ACRE2 and for a relay, several racks on one box, a tower destroyed. VR has no towers of its own; how many a map has and how long
* that takes is in the RPT of the server round on Altis ("towers found in"). Uses functions of the suites racks and relaySignal.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["relayTowers"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

// [class, height of the antenna, sockets, what its box hangs on]
#define TOWERS [["Land_TTowerBig_1_F", 40, 6, "post"], ["Land_TTowerBig_2_F", 48, 6, "post"], ["Land_TTowerSmall_1_F", 12, 2, "clamps"], ["Land_TTowerSmall_2_F", 16, 2, "clamps"], ["Land_Communication_F", 30, 4, "post"]]
#define MOUNTED 2

[
    ["All five towers are found and get a box at their foot, on the ground and free", {
        params ["_ctx"];
        private _towers = [];
        { _towers pushBack (createVehicle [_x select 0, [5200 + 60 * _forEachIndex, 2200, 0], [], 0, "CAN_COLLIDE"]) } forEach TOWERS;
        private _relay = createVehicle ["acrex_relay_medium", [5200, 2300, 0], [], 0, "CAN_COLLIDE"];
        uiSleep 1;
        private _found = [];
        isNil { _found = [] call acrex_relay_towers_fnc_findTowers };
        ["found, without the mod's own relay tower", [_towers - _found, _relay in _found], [[], false], _found] call autotest_fnc_checkEqual;
        deleteVehicle _relay;

        private _before = count acrex_relay_towers_boxes;
        isNil { [2] call acrex_relay_towers_fnc_placeBoxes };
        ["setting None: no box", count acrex_relay_towers_boxes, _before] call autotest_fnc_checkEqual;
        ["the search of the map has ended", [{ acrex_relay_towers_search isEqualTo [] }, 30] call autotest_fnc_waitFor] call autotest_fnc_check;
        // a rack that wanted to connect at mission start, before there was a box
        private _early = createVehicle ["Box_NATO_Equip_F", [5205, 2212, 0], [], 0, "CAN_COLLIDE"];
        _early allowDamage false;
        [_early, [["slots", 1], ["reach", 20]]] call acrex_racks_fnc_initRack;
        [_early, [], true] call acrex_racks_fnc_fillRack;
        ["a rack connects at start: nothing there yet", isNull ([_early] call acrex_racks_fnc_getExternalAntenna)] call autotest_fnc_check;
        private _boxes = [];
        isNil { _boxes = _towers apply { [_x] call acrex_relay_towers_fnc_addBox } };
        uiSleep 0.5;
        ["it is connected as soon as the box of its tower is there", [_early] call acrex_racks_fnc_getExternalAntenna, _boxes select 0] call autotest_fnc_checkEqual;
        deleteVehicle _early;
        {
            _x params ["_class", "_height", "_sockets", "_mounting"];
            private _tower = _towers select _forEachIndex;
            private _box = _boxes select _forEachIndex;
            private _pos = getPosATL _box;
            private _away = _box distance2D _tower;
            [format ["%1: box %2 m from its middle, size of the tower %3", _class, _away toFixed 1, (boundingBoxReal _tower) select [0, 2]]] call autotest_fnc_log;
            [_class + ": on the ground, at most 10 m from the middle", [abs (_pos select 2) < 0.1, _away <= 10], [true, true], [_pos, _away]] call autotest_fnc_checkEqual;
            [_class + ": its sockets, covers and mounting", [
                [1, 2, 3, 4, 5, 6] select { _box animationSourcePhase format ["socket_%1", _x] == 0 },
                [1, 2, 3, 4, 5, 6] select { _box animationSourcePhase format ["cover_%1", _x] == 0 },
                ["post", "clamps", "wall"] select { _box animationSourcePhase _x == 0 }, _box getVariable ["acrex_racks_maxRacks", 0]
            ], [[1, 2, 3, 4, 5, 6] select { _x <= _sockets }, [1, 2, 3, 4, 5, 6] select { _x > _sockets }, [_mounting], _sockets]] call autotest_fnc_checkEqual;
            // rays through the housing from side to side hit nothing but the box
            private _middle = (getPosASL _box) vectorAdd [0, 0, 0.9];
            private _hits = [];
            {
                _hits append ((lineIntersectsSurfaces [_middle vectorAdd _x, _middle vectorDiff _x, _box, objNull, true, -1, "GEOM", "NONE"]) apply { _x select 2 });
            } forEach [_box vectorModelToWorld [0.18, 0, 0], _box vectorModelToWorld [0.18, 0.07, 0], _box vectorModelToWorld [0.18, -0.07, 0]];
            [_class + ": clear of the tower", _hits, []] call autotest_fnc_checkEqual;
            private _base = [_box, 0] call acrex_relay_towers_fnc_getAntennaBase;
            private _tip = _base vectorAdd (vectorUp _box vectorMultiply getNumber (configFile >> "CfgAcreComponents" >> "ACRE_643CM_VHF_TNC" >> "height"));
            [_class + ": antenna at the top", _tip vectorDistance ((getPosASL _tower) vectorAdd [0, 0, _height]) < 0.05, [_tip, _height]] call autotest_fnc_check;
        } forEach TOWERS;
        // the mission maker's number of sockets, here for the last tower
        private _setting = acrex_relay_towers_set_racks_Communication;
        ["setting: starts with the number of the list", _setting, 4] call autotest_fnc_checkEqual;
        private _shown = [1, 6] apply {
            acrex_relay_towers_set_racks_Communication = _x;
            private _other = objNull;
            isNil { _other = [_towers select 4] call acrex_relay_towers_fnc_addBox };
            uiSleep 0.3;
            private _sockets = { _other animationSourcePhase format ["socket_%1", _x] == 0 } count [1, 2, 3, 4, 5, 6];
            private _racks = _other getVariable ["acrex_racks_maxRacks", 0];
            deleteVehicle _other;
            [_sockets, _racks]
        };
        acrex_relay_towers_set_racks_Communication = _setting;
        ["setting: 1 and 6 sockets, and as many racks", _shown, [[1, 1], [6, 6]]] call autotest_fnc_checkEqual;
        // one is kept for the next test
        { if (_forEachIndex > 0) then { deleteVehicle _x } } forEach _towers;
        private _gone = [{ (_this select [1]) findIf { !isNull _x } == -1 }, 5, _boxes] call autotest_fnc_waitFor;
        ["towers deleted: their boxes are gone within 5 s, the other one stays", [_gone, isNull (_boxes select 0)], [true, false]] call autotest_fnc_checkEqual;
        _ctx set ["tower", _towers select 0];
        _ctx set ["box", _boxes select 0];
    }, 60],

    ["Two racks on one tower: the antenna at the top for both, a third one is refused, all ends with the tower", {
        params ["_ctx"];
        if !("box" in _ctx) exitWith { ["no box from the test before"] call autotest_fnc_skip };
        private _tower = _ctx get "tower";
        private _box = _ctx get "box";
        call autotest_racks_fnc_player;
        call autotest_relay_fnc_reset;
        private _racks = [];
        for "_i" from 0 to 2 do {
            private _rack = createVehicle ["Box_NATO_Equip_F", (getPosATL _box) vectorAdd [3, -2 + 2 * _i, 0], [], 0, "CAN_COLLIDE"];
            _rack allowDamage false;
            [_rack, [["slots", 1]]] call acrex_racks_fnc_initRack;
            _racks pushBack _rack;
        };
        _racks params ["_first", "_second", "_third"];
        player setPosASL ((getPosASL _first) vectorAdd [2, 0, 0]);
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _first, 0, _radio] call acrex_racks_fnc_mountRadioServer;
        ["mounted", [_first, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["the box is offered", _box in ([_first] call acrex_racks_fnc_findAntennas)] call autotest_fnc_check;
        _box setVariable ["acrex_racks_maxRacks", 2, true];
        ["two racks, the third one is refused", _racks apply { [_x, _box] call acrex_racks_fnc_connectServer }, [true, true, false]] call autotest_fnc_checkEqual;

        private _top = (getPosASL _tower) vectorAdd [0, 0, 40];
        private _fnc_antennas = { private _found = []; isNil { _found = [_radio] call acre_sys_components_fnc_findAntenna }; _found };
        private _there = [{ ((call (_this select 0)) findIf { (_x select 2) vectorDistance (_this select 1) < 0.1 }) != -1 }, 12, [_fnc_antennas, _top]] call autotest_fnc_waitFor;
        ["ACRE2 has the radio's antenna at the top, 40 m up", _there, [call _fnc_antennas, _top]] call autotest_fnc_check;
        [_first, 0, "relay"] call acrex_racks_fnc_setMode;
        private _relays = [{ private _radios = [_this select 0] call acrex_racks_fnc_getRelayRadios; _radios isNotEqualTo [] && { ((_radios select 0) select 2) vectorDistance (_this select 1) < 0.1 } }, 5, [_first, _top]] call autotest_fnc_waitFor;
        ["as a relay too", _relays, [_first] call acrex_racks_fnc_getRelayRadios] call autotest_fnc_check;
        private _cable = _first getVariable ["acrex_racks_cable", []];
        private _fnc_socket = {
            params ["_rack"];
            private _end = (_rack getVariable ["acrex_racks_cable", [objNull, objNull]]) select 1;
            ([1, 2, 3, 4, 5, 6] select { (getPosWorld _end) vectorDistance (_box modelToWorldWorld (_box selectionPosition [format ["connector_%1", _x], "Memory"])) < 0.02 }) param [0, -1]
        };
        ["its cable is there", count _cable, 4] call autotest_fnc_checkEqual;
        ["each rack has its own socket", [_first, _second] apply { [_x] call _fnc_socket }, [1, 2]] call autotest_fnc_checkEqual;
        // a socket that gets free is used again
        [_first] call acrex_racks_fnc_disconnectServer;
        [_third, _box] call acrex_racks_fnc_connectServer;
        ["the third rack gets the free socket, the second one keeps its own", [_third, _second] apply { [_x] call _fnc_socket }, [1, 2]] call autotest_fnc_checkEqual;
        [_third] call acrex_racks_fnc_disconnectServer;
        ["the first one is back on it", [[_first, _box] call acrex_racks_fnc_connectServer, [_first] call _fnc_socket], [true, 1]] call autotest_fnc_checkEqual;

        _tower setDamage [1, false];
        private _ended = [{ isNull (_this select 0) && { (_this select 1) findIf { !isNull ([_x] call acrex_racks_fnc_getExternalAntenna) } == -1 } }, 5, [_box, _racks]] call autotest_fnc_waitFor;
        ["tower destroyed: the box is gone and both racks are disconnected within 5 s", _ended] call autotest_fnc_check;
        private _own = [{ private _found = call (_this select 0); count _found == 1 && { ((_found select 0) select 0) == "ACRE_100CM_VHF_TNC" } }, 5, [_fnc_antennas]] call autotest_fnc_waitFor;
        ["the radio has its own antenna again", _own, call _fnc_antennas] call autotest_fnc_check;
        { deleteVehicle _x } forEach (_racks + [_tower]);
        call autotest_relay_fnc_reset;
    }, 90]
]
