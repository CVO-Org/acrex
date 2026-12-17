/*
* Author: Zorn
* Suite: Radio Station Racks (addon racks) on a plain box: slots, mounting and taking out all five radios, two requests at the
* same moment, answers that never come, and what is left when a rack is deleted or destroyed. One machine only: what two
* players see is checked by the local server round (tools\mptest-local.ps1).
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["racks"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

#define ORIGIN [4600, 2200, 0]
// [radio class, rack class, the radio's own antenna, vehicle antenna of the rack]
#define RADIOS [\
    ["ACRE_PRC117F", "ACRE_VRC103", "ACRE_123CM_VHF_TNC", "ACRE_270CM_VEH_BNC"],\
    ["ACRE_PRC152", "ACRE_VRC110", "ACRE_100CM_VHF_TNC", "ACRE_270CM_VEH_BNC"],\
    ["ACRE_PRC148", "ACRE_VRC111", "ACRE_100CM_VHF_TNC", "ACRE_270CM_VEH_BNC"],\
    ["ACRE_PRC77", "ACRE_VRC64", "ACRE_AT271_38", "ACRE_AS1729_38"],\
    ["ACRE_SEM70", "ACRE_SEM90", "ACRE_SEM70_LONG_BNC", "ACRE_FA80_BNC"]\
]
// states of a slot (addons\racks\script_component.hpp)
#define EMPTY 0
#define MOUNTING 1
#define MOUNTED 2
#define STEP_RELEASE 2

// globals: the tests run later, from autotest_fnc_runAll, where this file's local variables are gone

/*
 * The player as this suite needs them, whatever suite ran before or none: an empty large backpack, and no radio but one AN/PRC-343.
 * That one fits no rack and stays all the time, because ACRE2 runs into script errors when the last radio goes.
 * Returns whether it worked, else the suite ends
 */
autotest_racks_fnc_player = {
    player setPosASL AGLToASL ORIGIN;
    private _ready = [{ !isNil "ACRE_DATA_SYNCED" && { ACRE_DATA_SYNCED } && { !isNil "ACRE_SERVER_INIT" } && { !isNil "ACRE_MAP_LOADED" } && { ACRE_MAP_LOADED } }, 60] call autotest_fnc_waitFor;
    if (!_ready) exitWith { autotest_endSuite = "ACRE2 isn't ready after 60 s"; false };

    { player removeItem _x } forEach (items player select { (_x select [0, 5]) == "ACRE_" && { toLower _x find "acre_prc343" != 0 } });
    removeBackpackGlobal player;
    player addBackpackGlobal "B_Kitbag_rgr";
    clearAllItemsFromBackpack player;
    if (items player findIf { toLower _x find "acre_prc343" == 0 } == -1) then { player addItemToBackpack "ACRE_PRC343" };
    private _own = [{ items player findIf { toLower _x find "acre_prc343_id_" == 0 } != -1 && { !isNil "ACRE_ACTIVE_RADIO" } }, 30] call autotest_fnc_waitFor;
    if (!_own) then { autotest_endSuite = format ["the player has no AN/PRC-343 with an ID after 30 s, backpack '%1', items %2", backpack player, items player] };
    _own
};

/*
 * A box as a Radio Station Rack next to the player. 0: settings, 1: place in a row, for several at once (default: 0)
 */
autotest_racks_fnc_box = {
    params ["_settings", ["_place", 0]];
    player setPosASL AGLToASL ORIGIN;
    private _box = createVehicle ["Box_NATO_Equip_F", ORIGIN vectorAdd [2, 2 * _place, 0], [], 0, "CAN_COLLIDE"];
    _box allowDamage false;
    [_box, _settings] call acrex_racks_fnc_initRack;
    _box
};

/*
 * A new radio for the player. 0: class. Returns its ID in lower case. Without one there is nothing left to test: the suite ends
 */
autotest_racks_fnc_newRadio = {
    params ["_class"];
    private _fnc_list = { ([] call acre_api_fnc_getCurrentRadioList) apply { toLower _x } };
    private _before = call _fnc_list;
    if !(player canAddItemToBackpack _class) exitWith {
        autotest_endSuite = format ["no room for %1 in the player's backpack '%2', items %3", _class, backpack player, items player];
        uiSleep 1;
        ""
    };
    player addItemToBackpack _class;
    private _start = toLower _class + "_id_";
    private _until = diag_tickTime + 10;
    private _new = [];
    waitUntil { uiSleep 0.2; _new = ((call _fnc_list) - _before) select { _x find _start == 0 }; _new isNotEqualTo [] || { diag_tickTime > _until } };
    if (_new isEqualTo []) then {
        autotest_endSuite = format ["the player got no %1 with an ID within 10 s, items %2", _class, items player];
        // the suite ends in the meantime
        uiSleep 1;
    };
    _new param [0, ""]
};

/*
 * 0: object, 1: slot, 2: state, 3: seconds (default: 20). Whether the slot gets there in time. When no radio gets into a rack any
 * more, the suite ends
 */
autotest_racks_fnc_waitState = {
    params ["_object", "_slot", "_state", ["_time", 20]];
    private _there = [{
        params ["_object", "_slot", "_state"];
        (((_object getVariable ["acrex_racks_slots", []]) param [_slot, []]) param [2, -1]) == _state
    }, _time, [_object, _slot, _state]] call autotest_fnc_waitFor;
    if (!_there && { _state == MOUNTED }) then {
        autotest_endSuite = format ["no radio in slot %1 within %2 s, slots %3", _slot + 1, _time, _object getVariable ["acrex_racks_slots", []]];
    };
    _there
};

/*
 * Where a radio is: [with the player, in the slots of the object, on the ground around], how often each
 */
autotest_racks_fnc_where = {
    params ["_radio", "_object"];
    private _ground = 0;
    {
        (getItemCargo _x) params ["_classes", "_counts"];
        { if (_x == _radio) then { _ground = _ground + (_counts select _forEachIndex) } } forEach _classes;
    } forEach (nearestObjects [player, ["GroundWeaponHolder", "WeaponHolderSimulated"], 15]);
    [{ _x == _radio } count items player, { _x == _radio } count ([_object] call acrex_racks_fnc_getRadios), _ground]
};

/*
 * What ACRE2 knows about a radio: [power source, mW it sends with]
 */
autotest_racks_fnc_power = {
    params ["_radio"];
    private _return = ["", -1];
    isNil {
        // the PRC-148 keeps its channel data and doesn't notice another power
        [_radio, "cachedFullChannels", []] call acre_sys_data_fnc_setScratchData;
        private _raw = acre_sys_data_radioData getVariable _radio;
        private _data = [_radio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
        _return = [_raw getVariable ["powerSource", "BAT"], _data getVariable ["power", -1]];
    };
    _return
};

/*
 * Antennas a radio sends with (classes)
 */
autotest_racks_fnc_antennas = {
    params ["_radio"];
    private _found = [];
    isNil { _found = ([_radio] call acre_sys_components_fnc_findAntenna) apply { _x select 0 } };
    _found
};

/*
 * ACRE2's rack objects that belong to no object any more, or to this one
 */
autotest_racks_fnc_rackObjects = {
    params ["_object"];
    (nearestObjects [[-1000, -1000], ["ACRE_baseRack"], 1, true]) select { private _owner = _x getVariable ["acre_sys_rack_rackVehicle", objNull]; isNull _owner || { _owner isEqualTo _object } }
};

/*
 * A mounting that waits for the player's machine, without asking it: as when the answer gets lost.
 * 0: object, 1: slot, 2: radio, 3: unit, 4: rack ID or "". Returns the job ID
 */
autotest_racks_fnc_silentJob = {
    params ["_object", "_slot", "_radio", "_unit", "_rack"];
    private _id = 0;
    isNil {
        [_object, _slot, _radio, _unit] call acrex_racks_fnc_addJob;
        private _job = acrex_racks_jobs select (count acrex_racks_jobs - 1);
        _job set ["rack", _rack];
        _job set ["step", STEP_RELEASE];
        _job set ["until", CBA_missionTime + 1];
        _id = _job get "id";
        [_object, _slot, _radio, _rack, MOUNTING] call acrex_racks_fnc_setSlot;
    };
    _id
};

/*
 * A ground spike east of the player. 0: metres east, 1: metres north (default: 0), 2: class (default: without mast)
 */
autotest_racks_fnc_spike = {
    params ["_east", ["_north", 0], ["_class", "vhf30108spike"]];
    private _spike = createVehicle [_class, ORIGIN vectorAdd [_east, _north, 0], [], 0, "CAN_COLLIDE"];
    _spike setVectorDirAndUp [[0, 1, 0], [0, 0, 1]];
    _spike
};

/*
 * Whether a rack is connected to this antenna, objNull for none: [antenna, cable there, the antenna knows the rack]
 */
autotest_racks_fnc_connection = {
    params ["_object", "_antenna"];
    private _cable = _object getVariable ["acrex_racks_cable", []];
    [([_object] call acrex_racks_fnc_getExternalAntenna) isEqualTo _antenna, _cable isNotEqualTo [] && { !isNull (_cable select 0) }, _object in (_antenna getVariable ["acrex_racks_connectedRacks", []])]
};

/*
 * Waits until the rack isn't connected any more (0: rack, 1: antenna, 2: seconds). Connected, cable and mark of ACRE2 gone
 */
autotest_racks_fnc_waitFree = {
    params ["_object", "_antenna", "_time"];
    [{
        params ["_object", "_antenna"];
        isNull ([_object] call acrex_racks_fnc_getExternalAntenna) && { (_object getVariable ["acrex_racks_antennaPlace", []]) isEqualTo [] } && { (_object getVariable ["acrex_racks_cable", []]) isEqualTo [] }
        && { isNull _antenna || { (_antenna getVariable ["acre_sys_gsa_connectedRadio", ""]) isEqualTo "" && { !([_antenna] call acrex_racks_fnc_hasRacks) } } }
    }, _time, [_object, _antenna]] call autotest_fnc_waitFor
};

/*
 * Whether a radio has exactly this antenna within 5 s
 */
autotest_racks_fnc_waitAntenna = {
    params ["_radio", "_class"];
    [{ ([_this select 0] call autotest_racks_fnc_antennas) isEqualTo [_this select 1] }, 5, [_radio, _class]] call autotest_fnc_waitFor
};

/*
 * What Zeus does in the window of the module, without a mouse. 0: object, 1: [[key, slot, value], ...] to pick or type, 2: called with the
 * window open <CODE>, 3: exit code, 1 for OK. Returns [opened, lines shown, controls, changes sent or [] for none]
 */
autotest_racks_fnc_zeusWindow = {
    params ["_object", ["_edits", []], ["_meanwhile", {}], ["_exitCode", 1]];
    autotest_racks_sent = [];
    private _handler = ["acrex_racks_edit", { autotest_racks_sent = _this select 2 }] call CBA_fnc_addEventHandler;
    private _result = [];
    isNil {
        private _opened = [_object] call acrex_racks_fnc_openEdit;
        private _display = uiNamespace getVariable ["acrex_racks_editDisplay", displayNull];
        private _lines = _display getVariable ["acrex_racks_lines", []];
        private _controls = _display getVariable ["acrex_racks_controls", []];
        _result = [_opened, _lines, count (_controls select { !isNull _x })];
        {
            _x params ["_key", "_slot", "_value"];
            private _index = _lines findIf { (_x select 0) isEqualTo _key && { (_x select 1) == _slot } };
            if (_index == -1) then { continue };
            private _options = (_lines select _index) select 3;
            if (_options isEqualTo []) then { (_controls select _index) ctrlSetText _value } else { (_controls select _index) lbSetCurSel (_options findIf { (_x select 0) isEqualTo _value }) };
        } forEach _edits;
    };
    call _meanwhile;
    isNil { (uiNamespace getVariable ["acrex_racks_editDisplay", displayNull]) closeDisplay _exitCode };
    uiSleep 0.5;
    ["acrex_racks_edit", _handler] call CBA_fnc_removeEventHandler;
    _result + [autotest_racks_sent]
};
// whether the player can use a rack radio. Unscheduled, as ACRE2 asks: on foot beside a rack that nobody may use, its function works with
// a variable it never sets (sys_core fnc_hasAccessToVehicleSystem, _role), and a script that can be suspended logs that as an error
autotest_racks_fnc_accessible = {
    params ["_radio"];
    private _can = false;
    isNil { _can = [_radio, player] call acre_sys_rack_fnc_isRadioAccessible };
    _can
};
autotest_racks_fnc_clean = {
    params ["_object"];
    deleteVehicle _object;
    { deleteVehicle _x } forEach (nearestObjects [ORIGIN, ["vhf30108spike", "vhf30108Item"], 60]);
    { player removeItem _x } forEach (items player select { (_x select [0, 5]) == "ACRE_" && { toLower _x find "acre_prc343" != 0 } });
    { deleteVehicle _x } forEach (nearestObjects [ORIGIN, ["GroundWeaponHolder", "WeaponHolderSimulated"], 30]);
    uiSleep 1;
};

[
    ["The player starts with an empty backpack and one AN/PRC-343", {
        ["ready", call autotest_racks_fnc_player, [backpack player, items player]] call autotest_fnc_check;
        ["no radio that fits a rack", items player select { ([_x] call acrex_racks_fnc_getRadioClass) isNotEqualTo "" }, []] call autotest_fnc_checkEqual;
        ["room for each of the five", RADIOS select { !(player canAddItemToBackpack (_x select 0)) }, []] call autotest_fnc_checkEqual;
    }, 120],

    ["Config: five radios, each with its rack", {
        {
            _x params ["_radio", "_rack"];
            private _config = configFile >> "acrex_racks_radios" >> _radio;
            [_radio + " fits " + _rack, getText (_config >> "rack"), _rack] call autotest_fnc_checkEqual;
            private _rackConfig = configFile >> "CfgAcreComponents" >> _rack;
            private _plug = (getArray (_rackConfig >> "connectors") param [getNumber (_config >> "rackConnector"), []]) param [1, -1];
            private _socket = (getArray (configFile >> "CfgAcreComponents" >> _radio >> "connectors") param [getNumber (_config >> "radioConnector"), []]) param [1, -2];
            [_radio + ": plug and socket fit", _plug, _socket] call autotest_fnc_checkEqual;
            [_rack + " mounts with our function", getText (_rackConfig >> "Interfaces" >> "CfgAcreDataInterface" >> "mountRadio"), "acrex_racks_fnc_handleMount"] call autotest_fnc_checkEqual;
            [_rack + " still has ACRE2's other functions", getText (_rackConfig >> "Interfaces" >> "CfgAcreDataInterface" >> "unmountRadio") isNotEqualTo ""] call autotest_fnc_check;
        } forEach RADIOS;
        ["no radio without a rack", ["ACRE_PRC343", "acre_bf888s_id_3", "ItemRadio", ""] apply { [_x] call acrex_racks_fnc_getRadioClass }, ["", "", "", ""]] call autotest_fnc_checkEqual;
        ["radio ID to class", ["acre_prc152_id_12"] call acrex_racks_fnc_getRadioClass, "ACRE_PRC152"] call autotest_fnc_checkEqual;
    }],

    ["A new rack has empty slots and no ACRE2 rack", {
        private _box = [[["slots", 3]]] call autotest_racks_fnc_box;
        ["it is a rack", [_box] call acrex_racks_fnc_isRack] call autotest_fnc_check;
        ["three empty slots", _box getVariable ["acrex_racks_slots", []], [["", "", EMPTY], ["", "", EMPTY], ["", "", EMPTY]]] call autotest_fnc_checkEqual;
        ["prepared by ACRE2 within 20 s", [{ [_this] call acre_api_fnc_areVehicleRacksInitialized }, 20, _box] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["no ACRE2 rack", [_box] call acre_sys_rack_fnc_getVehicleRacks, []] call autotest_fnc_checkEqual;
        ["a second time: refused", [_box, [["slots", 2]]] call acrex_racks_fnc_initRack, false] call autotest_fnc_checkEqual;
        private _other = createVehicle ["Box_NATO_Equip_F", ORIGIN vectorAdd [5, 0, 0], [], 0, "CAN_COLLIDE"];
        ["no slots in the config and none given: refused", [_other] call acrex_racks_fnc_initRack, false] call autotest_fnc_checkEqual;
        ["six slots: refused", [_other, [["slots", 6]]] call acrex_racks_fnc_initRack, false] call autotest_fnc_checkEqual;
        deleteVehicle _other;
        [_box] call autotest_racks_fnc_clean;
    }, 60],

    ["All five radios: mounted and taken out, own antenna, no extra power", {
        private _box = [[["slots", 1]]] call autotest_racks_fnc_box;
        {
            _x params ["_class", "_rackClass", "_antenna"];
            private _radio = [_class] call autotest_racks_fnc_newRadio;
            private _before = [_radio] call autotest_racks_fnc_power;

            [player, _box, 0, _radio] call acrex_racks_fnc_mountRadio;
            private _start = diag_tickTime;
            [_class + ": mounted within 10 s", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
            [format ["%1 mounted after %2 s", _class, (diag_tickTime - _start) toFixed 2]] call autotest_fnc_log;
            [_class + ": only in the rack", [_radio, _box] call autotest_racks_fnc_where, [0, 1, 0]] call autotest_fnc_checkEqual;
            private _racks = [_box] call acre_sys_rack_fnc_getVehicleRacks;
            [_class + ": one ACRE2 rack, of the right kind", _racks apply { [_x] call acre_sys_rack_fnc_getRackBaseClassname }, [_rackClass]] call autotest_fnc_checkEqual;
            [_class + ": ACRE2 has it in that rack", toLower ([_racks param [0, ""]] call acre_sys_rack_fnc_getMountedRadio), _radio] call autotest_fnc_checkEqual;
            // ACRE2 looks for the objects of the radios once a second
            [{ ([_this select 0] call acre_sys_radio_fnc_getRadioObject) isEqualTo (_this select 1) }, 15, [_radio, _box]] call autotest_fnc_waitFor;
            uiSleep 1.5;
            [_class + ": only its own antenna", [_radio] call autotest_racks_fnc_antennas, [_antenna]] call autotest_fnc_checkEqual;
            [_class + ": power as before", [_radio] call autotest_racks_fnc_power, _before] call autotest_fnc_checkEqual;

            [player, _box, 0, _radio] call acrex_racks_fnc_takeRadio;
            [_class + ": slot empty within 5 s", [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState] call autotest_fnc_check;
            [_class + ": only with the player", [_radio, _box] call autotest_racks_fnc_where, [1, 0, 0]] call autotest_fnc_checkEqual;
            [_class + ": no ACRE2 rack left", [[_box] call acre_sys_rack_fnc_getVehicleRacks, count ([_box] call autotest_racks_fnc_rackObjects)], [[], 0]] call autotest_fnc_checkEqual;
            [_class + ": power as before, taken out", [_radio] call autotest_racks_fnc_power, _before] call autotest_fnc_checkEqual;
            player removeItem _radio;
        } forEach RADIOS;
        [_box] call autotest_racks_fnc_clean;
    }, 240],

    ["Five slots filled at once with new radios, as at mission start", {
        private _box = [[["slots", 5]]] call autotest_racks_fnc_box;
        private _classes = RADIOS apply { _x select 0 };
        isNil { { [_box, _forEachIndex, _x, 2] call acrex_racks_fnc_createRadio } forEach _classes };
        ["every slot is being filled", ((_box getVariable ["acrex_racks_slots", []]) apply { _x select 2 }), [MOUNTING, MOUNTING, MOUNTING, MOUNTING, MOUNTING]] call autotest_fnc_checkEqual;
        { [format ["slot %1 ready within 60 s", _forEachIndex + 1], [_box, _forEachIndex, MOUNTED, 60] call autotest_racks_fnc_waitState] call autotest_fnc_check } forEach _classes;
        private _radios = [_box] call acrex_racks_fnc_getRadios;
        ["each slot has its radio", _radios apply { [_x] call acrex_racks_fnc_getRadioClass }, _classes] call autotest_fnc_checkEqual;
        private _racks = [_box] call acre_sys_rack_fnc_getVehicleRacks;
        ["five ACRE2 racks, each in one slot", [count _racks, count (_racks arrayIntersect ((_box getVariable ["acrex_racks_slots", []]) apply { _x select 1 }))], [5, 5]] call autotest_fnc_checkEqual;
        ["no extra power", _radios apply { ([_x] call autotest_racks_fnc_power) select 0 }, ["BAT", "BAT", "BAT", "BAT", "BAT"]] call autotest_fnc_checkEqual;
        ["PRC-152 on channel 2 within 10 s", [{ [_this] call acre_api_fnc_getRadioChannel == 2 }, 10, _radios select 1] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["one more radio: refused", [_box, 1, "ACRE_PRC152"] call acrex_racks_fnc_createRadio, false] call autotest_fnc_checkEqual;
        private _menu = [_box, player] call acrex_racks_fnc_rackActions;
        ["menu: one entry per slot and the station name", count _menu, 6] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 150],

    ["The menu mounts and takes out, ACRE2's own action is not needed", {
        private _box = [[["slots", 1]]] call autotest_racks_fnc_box;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _fnc_menu = { private _list = []; isNil { _list = [_box, player] call acrex_racks_fnc_rackActions }; _list select { ((_x select 0) select 0) != "acrex_racks_rename" } };
        // [list, name]: runs the action and returns whether it was there
        private _fnc_run = {
            params ["_list", "_name"];
            private _index = _list findIf { ((_x select 0) select 0) == _name };
            if (_index == -1) exitWith { false };
            private _action = (_list select _index) select 0;
            isNil { [_box, player, _action select 6] call (_action select 3) };
            true
        };
        ["offers the player's radio", (call _fnc_menu) apply { toLower ((_x select 0) select 0) }, [_radio]] call autotest_fnc_checkEqual;
        ["mount it", [call _fnc_menu, _radio] call _fnc_run] call autotest_fnc_check;
        ["mounted within 10 s", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        private _list = call _fnc_menu;
        private _index = _list findIf { ((_x select 0) select 0) == "acre_sys_rack_mountedRadio" };
        ["shows the mounted radio", _index != -1] call autotest_fnc_check;
        if (_index != -1) then {
            private _action = (_list select _index) select 0;
            private _children = [];
            isNil { _children = [_box, player, _action select 6] call (_action select 5) };
            ["unmount", [_children, "acre_sys_rack_unmount"] call _fnc_run] call autotest_fnc_check;
        };
        ["slot empty within 5 s", [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["radio with the player", [_radio, _box] call autotest_racks_fnc_where, [1, 0, 0]] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 60],

    ["Two requests at the same moment: the first one wins", {
        private _box = [[["slots", 2]]] call autotest_racks_fnc_box;
        private _first = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _second = ["ACRE_PRC148"] call autotest_racks_fnc_newRadio;
        private _answers = [];
        isNil {
            _answers pushBack ([player, _box, 0, _first] call acrex_racks_fnc_mountRadioServer);
            _answers pushBack ([player, _box, 0, _second] call acrex_racks_fnc_mountRadioServer);
            _answers pushBack ([player, _box, 1, _first] call acrex_racks_fnc_mountRadioServer);
        };
        ["same slot, and the same radio in two slots: refused", _answers, [true, false, false]] call autotest_fnc_checkEqual;
        ["mounted within 10 s", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["the first radio is in the rack", [_first, _box] call autotest_racks_fnc_where, [0, 1, 0]] call autotest_fnc_checkEqual;
        ["the second one stayed with the player", [_second, _box] call autotest_racks_fnc_where, [1, 0, 0]] call autotest_fnc_checkEqual;
        _answers = [];
        isNil {
            _answers pushBack ([player, _box, 0, _first] call acrex_racks_fnc_takeRadioServer);
            _answers pushBack ([player, _box, 0, _first] call acrex_racks_fnc_takeRadioServer);
        };
        ["taken out twice: refused", _answers, [true, false]] call autotest_fnc_checkEqual;
        [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState;
        // ACRE2's server looks for doubled radios every 10 s
        uiSleep 12;
        ["still one radio, with its old ID", [_first, _box] call autotest_racks_fnc_where, [1, 0, 0]] call autotest_fnc_checkEqual;
        ["and no other PRC-152", { _x find "acre_prc152" == 0 } count (items player apply { toLower _x }), 1] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["Closed, too far away, not allowed: refused, the radio stays", {
        private _box = [[["slots", 2], ["allowedRadios", ["ACRE_PRC152"]]]] call autotest_racks_fnc_box;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _other = ["ACRE_PRC148"] call autotest_racks_fnc_newRadio;
        ["a radio that isn't allowed here", [player, _box, 0, _other] call acrex_racks_fnc_mountRadioServer, false] call autotest_fnc_checkEqual;
        [_box, false] call acrex_racks_fnc_setOpen;
        ["closed: not mounted", [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer, false] call autotest_fnc_checkEqual;
        ["closed: no menu", [_box, player] call acrex_racks_fnc_rackActions, []] call autotest_fnc_checkEqual;
        [_box, true] call acrex_racks_fnc_setOpen;
        player setPosASL AGLToASL (ORIGIN vectorAdd [30, 0, 0]);
        ["28 m away: not mounted", [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer, false] call autotest_fnc_checkEqual;
        player setPosASL AGLToASL ORIGIN;
        ["no such slot", [player, _box, 2, _radio] call acrex_racks_fnc_mountRadioServer, false] call autotest_fnc_checkEqual;
        ["both radios with the player", [_radio, _other] apply { [_x, _box] call autotest_racks_fnc_where }, [[1, 0, 0], [1, 0, 0]]] call autotest_fnc_checkEqual;

        ["open and close by: mounted", [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer] call autotest_fnc_check;
        [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState;
        private _rack = ([_box] call acre_sys_rack_fnc_getVehicleRacks) param [0, ""];
        // no answer for a rack that isn't there
        private _fnc_access = {
            private _ok = false;
            isNil {
                private _allowed = [_rack, "getState", "allowed"] call acre_sys_data_fnc_dataEvent;
                if (!isNil "_allowed") then { _ok = _allowed isEqualTo ["external"] };
            };
            _ok
        };
        ["ACRE2 lets players use it", call _fnc_access] call autotest_fnc_check;
        [_box, false] call acrex_racks_fnc_setOpen;
        ["closed: not any more", call _fnc_access, false] call autotest_fnc_checkEqual;
        ["closed: not taken out", [player, _box, 0, _radio] call acrex_racks_fnc_takeRadioServer, false] call autotest_fnc_checkEqual;
        ["closed: the radio stays mounted", [_radio, _box] call autotest_racks_fnc_where, [0, 1, 0]] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["The housing can keep the vehicle antenna of ACRE2's rack", {
        private _box = [[["slots", 1], ["antenna", "rack"]]] call autotest_racks_fnc_box;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _box, 0, _radio] call acrex_racks_fnc_mountRadio;
        ["mounted within 10 s", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        uiSleep 2.5;
        ["the rack's antenna counts", "ACRE_270CM_VEH_BNC" in ([_radio] call autotest_racks_fnc_antennas), [_radio] call autotest_racks_fnc_antennas] call autotest_fnc_check;
        [_box] call autotest_racks_fnc_clean;
    }, 60],

    ["The player's machine doesn't answer while mounting", {
        private _box = [[["slots", 2]]] call autotest_racks_fnc_box;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;

        // the server sees the radio in the inventory: it stays there
        private _id = [_box, 0, _radio, player, ""] call autotest_racks_fnc_silentJob;
        ["still in the inventory: slot free again within 5 s", [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["and the radio with the player", [_radio, _box] call autotest_racks_fnc_where, [1, 0, 0]] call autotest_fnc_checkEqual;

        // the answer comes after the server has given up: the radio goes back
        isNil {
            player removeItem _radio;
            [_id, true, player, _radio, _box] call acrex_racks_fnc_radioReleased;
        };
        ["answer too late: the radio comes back", [_radio, _box] call autotest_racks_fnc_where, [1, 0, 0]] call autotest_fnc_checkEqual;

        // out of the inventory, but the report is lost: the server owns it and mounts it
        [player, _box, 1, _radio] call acrex_racks_fnc_mountRadio;
        [_box, 1, MOUNTED, 10] call autotest_racks_fnc_waitState;
        isNil {
            private _rack = ((_box getVariable "acrex_racks_slots") select 1) select 1;
            [_rack, _radio] call acrex_racks_fnc_emptyRack;
            [_box, 1, _radio, player, _rack] call autotest_racks_fnc_silentJob;
        };
        ["report lost: nowhere for a moment", [_radio, _box] call autotest_racks_fnc_where, [0, 0, 0]] call autotest_fnc_checkEqual;
        ["mounted all the same within 5 s", [_box, 1, MOUNTED, 5] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["once, in the rack", [_radio, _box] call autotest_racks_fnc_where, [0, 1, 0]] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["A player who dies at that moment", {
        private _box = [[["slots", 1]]] call autotest_racks_fnc_box;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _unit = (createGroup west) createUnit ["B_Soldier_F", ORIGIN vectorAdd [0, 3, 0], [], 0, "CAN_COLLIDE"];
        _unit disableAI "ALL";
        // room for the radio
        { _unit removeItem _x } forEach items _unit;
        { _unit removeMagazine _x } forEach magazines _unit;
        isNil { player removeItem _radio; _unit addItemToVest _radio; _unit addItemToUniform _radio };
        // one copy is enough, wherever it fitted
        while { { _x == _radio } count items _unit > 1 } do { _unit removeItem _radio };
        ["the soldier has the radio", [_unit, _radio] call acrex_racks_fnc_hasRadio] call autotest_fnc_check;
        _unit setDamage 1;

        // mounting: dead before the radio was taken out
        private _id = [_box, 0, _radio, _unit, ""] call autotest_racks_fnc_silentJob;
        [_unit, _radio, _id, _box] call acrex_racks_fnc_releaseRadio;
        ["slot free again within 5 s", [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["the radio is still with the dead soldier", [_unit, _radio] call acrex_racks_fnc_hasRadio] call autotest_fnc_check;

        // taking out: dead before the radio arrived
        isNil {
            _unit removeItem _radio;
            [_radio, _unit, _box] call acrex_racks_fnc_addHandover;
        };
        uiSleep 1;
        ["the radio lies on the ground", [_radio, _box] call autotest_racks_fnc_where, [0, 0, 1]] call autotest_fnc_checkEqual;
        private _holder = (nearestObjects [_box, ["GroundWeaponHolder"], 10]) param [0, objNull];
        ["close to the rack", _holder distance _box < 2.5, _holder distance _box] call autotest_fnc_check;
        { deleteVehicle _x } forEach (nearestObjects [_box, ["GroundWeaponHolder"], 10]);

        // taking out: nobody there to answer at all
        private _radio2 = ["ACRE_PRC148"] call autotest_racks_fnc_newRadio;
        isNil {
            player removeItem _radio2;
            [_radio2, objNull, _box] call acrex_racks_fnc_addHandover;
        };
        uiSleep 1;
        ["the player has left: the server waits a moment", [_radio2, _box] call autotest_racks_fnc_where, [0, 0, 0]] call autotest_fnc_checkEqual;
        uiSleep 2;
        ["then the radio lies on the ground", [_radio2, _box] call autotest_racks_fnc_where, [0, 0, 1]] call autotest_fnc_checkEqual;
        ["nothing left to do", [acrex_racks_jobs, acrex_racks_handovers], [[], []]] call autotest_fnc_checkEqual;
        deleteVehicle _unit;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["Other scripts take the radio out: the slot follows ACRE2", {
        private _box = [[["slots", 1]]] call autotest_racks_fnc_box;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _box, 0, _radio] call acrex_racks_fnc_mountRadio;
        [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState;
        private _rack = ([_box] call acre_sys_rack_fnc_getVehicleRacks) param [0, ""];

        // one or two wrong readings
        [_rack, "setState", ["mountedRadio", ""]] call acre_sys_data_fnc_dataEvent;
        ["missing for a moment: not given out meanwhile", [player, _box, 0, _radio] call acrex_racks_fnc_takeRadioServer, false] call autotest_fnc_checkEqual;
        private _counted = [{ ((_this getVariable ["acrex_racks_missed_0", ["", 0]]) select 1) > 0 }, 3, _box] call autotest_fnc_waitFor;
        [_rack, "setState", ["mountedRadio", _radio]] call acre_sys_data_fnc_dataEvent;
        ["the check has noticed it", _counted] call autotest_fnc_check;
        uiSleep 4;
        ["there again: slot and rack unchanged", _box getVariable ["acrex_racks_slots", []], [[_radio, _rack, MOUNTED]]] call autotest_fnc_checkEqual;
        ["and the count starts again", isNil { _box getVariable "acrex_racks_missed_0" }] call autotest_fnc_check;

        [_rack, player] call acre_sys_rack_fnc_unmountRadio;
        ["slot empty within 6 s", [_box, 0, EMPTY, 6] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["radio with the player, no rack left", [[_radio, _box] call autotest_racks_fnc_where, [_box] call acre_sys_rack_fnc_getVehicleRacks], [[1, 0, 0], []]] call autotest_fnc_checkEqual;

        // a slot nobody works on
        [_box, 0, _radio, "", MOUNTING] call acrex_racks_fnc_setSlot;
        ["a slot left behind is free again within 5 s", [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        [_box] call autotest_racks_fnc_clean;
    }, 60],

    ["Deleted and destroyed with a radio in it: nothing left", {
        {
            private _title = _x;
            private _box = [[["slots", 2]]] call autotest_racks_fnc_box;
            private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
            [player, _box, 0, _radio] call acrex_racks_fnc_mountRadio;
            [_title + ": mounted within 10 s", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
            if (_title isEqualTo "deleted") then {
                deleteVehicle _box;
            } else {
                _box allowDamage true;
                _box setDamage 1;
            };
            uiSleep 2.5;
            [_title + ": no rack object left", count ([_box] call autotest_racks_fnc_rackObjects), 0] call autotest_fnc_checkEqual;
            [_title + ": not in the list any more, no jobs", [_box in acrex_racks_racks, acrex_racks_jobs], [false, []]] call autotest_fnc_checkEqual;
            [_title + ": the radio went with it", [_radio, _box] call autotest_racks_fnc_where, [0, 0, 0]] call autotest_fnc_checkEqual;
            if (!isNull _box) then {
                ["destroyed: slots empty", _box getVariable ["acrex_racks_slots", []], [["", "", EMPTY], ["", "", EMPTY]]] call autotest_fnc_checkEqual;
                ["destroyed: no rack", [_box] call acre_sys_rack_fnc_getVehicleRacks, []] call autotest_fnc_checkEqual;
            };
            [_box] call autotest_racks_fnc_clean;
        } forEach ["deleted", "destroyed"];
    }, 90],

    ["Mode: starts in Radio Operator Mode, the server switches it, it stays with the slot", {
        private _box = [[["slots", 2], ["modes", ["", "relay"]]]] call autotest_racks_fnc_box;
        private _fnc_modes = { [0, 1] apply { [_box, _x] call acrex_racks_fnc_getMode } };
        ["at the start: operator, and what was asked for", call _fnc_modes, ["operator", "relay"]] call autotest_fnc_checkEqual;

        autotest_racks_events = [];
        private _handler = ["acrex_racks_modeChanged", { autotest_racks_events pushBack (_this select [1, 2]) }] call CBA_fnc_addEventHandler;
        ["switch slot 1", [player, _box, 0, "relay"] call acrex_racks_fnc_switchModeServer] call autotest_fnc_check;
        ["a second request for the same mode changes nothing", [player, _box, 0, "relay"] call acrex_racks_fnc_switchModeServer] call autotest_fnc_check;
        ["both in Relay Mode, one event", [call _fnc_modes, autotest_racks_events], [["relay", "relay"], [[0, "relay"]]]] call autotest_fnc_checkEqual;
        ["no such mode, no such slot: refused", [[player, _box, 0, "other"], [player, _box, 2, "relay"]] apply { _x call acrex_racks_fnc_switchModeServer }, [false, false]] call autotest_fnc_checkEqual;
        [_box, false] call acrex_racks_fnc_setOpen;
        ["closed: refused", [player, _box, 0, "operator"] call acrex_racks_fnc_switchModeServer, false] call autotest_fnc_checkEqual;
        [_box, true] call acrex_racks_fnc_setOpen;
        ["still in Relay Mode", call _fnc_modes, ["relay", "relay"]] call autotest_fnc_checkEqual;
        ["acrex_racks_modeChanged", _handler] call CBA_fnc_removeEventHandler;

        // the menu has the switch while a radio is in the slot
        private _fnc_names = { private _list = []; isNil { _list = [_box, player, 0] call acrex_racks_fnc_slotActions }; _list apply { (_x select 0) select 0 } };
        ["empty slot: no switch", "acrex_racks_switchMode" in (call _fnc_names), false] call autotest_fnc_checkEqual;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
        ["mounted within 10 s", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["the mode stays when a radio goes in", [_box, 0] call acrex_racks_fnc_getMode, "relay"] call autotest_fnc_checkEqual;
        ["the menu has the switch", [{ "acrex_racks_switchMode" in (call _this) }, 5, _fnc_names] call autotest_fnc_waitFor, call _fnc_names] call autotest_fnc_check;

        ["all five radios can relay, others can't", (RADIOS apply { [_x select 0] call acrex_racks_fnc_canRelay }) + [["ACRE_PRC343"] call acrex_racks_fnc_canRelay], [true, true, true, true, true, false]] call autotest_fnc_checkEqual;
        // a radio that can't relay, as another mod could add one: only the slot's entry, for a moment
        private _mode = "";
        isNil {
            private _slots = _box getVariable "acrex_racks_slots";
            _box setVariable ["acrex_racks_slots", [["acre_prc343_id_1", "", MOUNTED], _slots select 1]];
            _mode = [_box, 0] call acrex_racks_fnc_getMode;
            _box setVariable ["acrex_racks_slots", _slots];
        };
        ["a radio that can't relay is in Radio Operator Mode", _mode, "operator"] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["Station name: R1, R2 and so on, no number twice, at most 20 characters", {
        // next to each other: boxes in the same place could push each other away
        private _place = -1;
        private _fnc_box = { _place = _place + 1; [[["slots", 1], ["name", _this]], _place] call autotest_racks_fnc_box };
        private _first = "" call _fnc_box;
        private _number = parseNumber (([_first] call acrex_racks_fnc_getName) select [1]);
        ["a number at the start", [_first] call acrex_racks_fnc_getName, format ["R%1", _number]] call autotest_fnc_checkEqual;
        private _second = "" call _fnc_box;
        ["the next one", [_second] call acrex_racks_fnc_getName, format ["R%1", _number + 1]] call autotest_fnc_checkEqual;
        // somebody gives the next number by hand
        private _third = (format ["r%1", _number + 2]) call _fnc_box;
        private _fourth = "" call _fnc_box;
        ["a number given by hand is left out", [_fourth] call acrex_racks_fnc_getName, format ["R%1", _number + 3]] call autotest_fnc_checkEqual;
        deleteVehicle _fourth;
        private _fifth = "" call _fnc_box;
        ["the number of a deleted one isn't used again", [_fifth] call acrex_racks_fnc_getName, format ["R%1", _number + 4]] call autotest_fnc_checkEqual;

        autotest_racks_events = [];
        private _handler = ["acrex_racks_nameChanged", { autotest_racks_events pushBack (_this select 1) }] call CBA_fnc_addEventHandler;
        ["renamed by a player", [[player, _first, "Tower North"] call acrex_racks_fnc_renameServer, [_first] call acrex_racks_fnc_getName, autotest_racks_events], [true, "Tower North", ["Tower North"]]] call autotest_fnc_checkEqual;
        ["acrex_racks_nameChanged", _handler] call CBA_fnc_removeEventHandler;
        [_first, "  <t color='#f00'>A&B</t>  "] call acrex_racks_fnc_setName;
        ["no tags, at most 20 characters", [_first] call acrex_racks_fnc_getName, "t color='#f00'AB/t"] call autotest_fnc_checkEqual;
        private _long = toString [196, 214, 220] + "1234567890123456789012";
        [_first, _long] call acrex_racks_fnc_setName;
        ["cut after 20 characters, umlauts count once", toArray ([_first] call acrex_racks_fnc_getName), (toArray _long) select [0, 20]] call autotest_fnc_checkEqual;
        [_first, false] call acrex_racks_fnc_setOpen;
        ["closed: a player can't rename it", [player, _first, "Other"] call acrex_racks_fnc_renameServer, false] call autotest_fnc_checkEqual;
        [_first, true] call acrex_racks_fnc_setOpen;

        // the dialog, closed with OK
        [_first] call acrex_racks_fnc_rename;
        private _display = uiNamespace getVariable ["acrex_racks_renameDisplay", displayNull];
        ["the dialog opens", !isNull _display] call autotest_fnc_check;
        if (!isNull _display) then {
            ["it shows the name", ctrlText (_display displayCtrl 7301), [_first] call acrex_racks_fnc_getName] call autotest_fnc_checkEqual;
            (_display displayCtrl 7301) ctrlSetText "";
            _display closeDisplay 1;
            ["empty: its number again within 3 s", [{ ([_this select 0] call acrex_racks_fnc_getName) isEqualTo (_this select 1) }, 3, [_first, format ["R%1", _number]]] call autotest_fnc_waitFor, [_first] call acrex_racks_fnc_getName] call autotest_fnc_check;
        };
        { deleteVehicle _x } forEach [_second, _third, _fifth];
        [_first] call autotest_racks_fnc_clean;
    }, 60],

    ["One setting per radio: switched off, players can't mount it, a mounted one stays", {
        private _box = [[["slots", 2]]] call autotest_racks_fnc_box;
        private _setting = "acrex_racks_set_allow_ACRE_PRC152";
        ["a setting for each radio, all on", RADIOS apply { missionNamespace getVariable ["acrex_racks_set_allow_" + (_x select 0), "none"] }, [true, true, true, true, true]] call autotest_fnc_checkEqual;
        private _mounted = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _other = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _box, 0, _mounted] call acrex_racks_fnc_mountRadioServer;
        ["mounted within 10 s", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;

        [_setting, false, 0, "server"] call CBA_settings_fnc_set;
        ["switched off within 5 s", [{ !(missionNamespace getVariable [_this, true]) }, 5, _setting] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["another one: refused", [player, _box, 1, _other] call acrex_racks_fnc_mountRadioServer, false] call autotest_fnc_checkEqual;
        private _menu = [];
        isNil { _menu = [_box, player, 1] call acrex_racks_fnc_slotActions };
        ["and not in the menu", _menu findIf { toLower ((_x select 0) select 0) == _other }, -1] call autotest_fnc_checkEqual;
        ["other radios still are", [_box, "ACRE_PRC148"] call acrex_racks_fnc_isRadioAllowed] call autotest_fnc_check;
        ["the mission maker's radio at start is", [_box, "ACRE_PRC152", false] call acrex_racks_fnc_isRadioAllowed] call autotest_fnc_check;
        uiSleep 4;
        ["the mounted one is still there after 4 s", [_box] call acrex_racks_fnc_getRadios, [_mounted, ""]] call autotest_fnc_checkEqual;
        ["and can be taken out", [player, _box, 0, _mounted] call acrex_racks_fnc_takeRadioServer] call autotest_fnc_check;
        [_setting, true, 0, "server"] call CBA_settings_fnc_set;
        ["switched on again within 5 s", [{ missionNamespace getVariable [_this, false] }, 5, _setting] call autotest_fnc_waitFor] call autotest_fnc_check;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["External antenna: connected without a radio, each radio gets it and has its own again when taken out", {
        private _box = [[["slots", 2]]] call autotest_racks_fnc_box;
        private _spike = [6] call autotest_racks_fnc_spike;
        private _mark = { _spike getVariable ["acre_sys_gsa_connectedRadio", ""] };
        // ACRE2's action for a player's own radio, as in the config
        private _fnc_offered = {
            private _player = player;
            private _target = _spike;
            private _ok = true;
            isNil { _ok = call compile getText (configFile >> "CfgVehicles" >> "vhf30108spike" >> "ACE_Actions" >> "ACE_MainActions" >> "ACRE_connect" >> "condition") };
            _ok
        };
        ["before: ACRE2's action is offered", call _fnc_offered] call autotest_fnc_check;
        ["empty rack: can be connected", [_box] call acrex_racks_fnc_canConnect] call autotest_fnc_check;
        ["connected", [_box, _spike, player] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        ["antenna, cable, and the antenna knows the rack", [_box, _spike] call autotest_racks_fnc_connection, [true, true, true]] call autotest_fnc_checkEqual;
        ["no mark of ACRE2 without a radio, its action isn't offered", [call _mark, call _fnc_offered], ["", false]] call autotest_fnc_checkEqual;
        ["a second time, and not free for another rack: refused", [[_box, _spike] call acrex_racks_fnc_connectServer, [_spike] call acrex_racks_fnc_isAntennaFree], [false, false]] call autotest_fnc_checkEqual;

        private _first = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _second = ["ACRE_PRC148"] call autotest_racks_fnc_newRadio;
        [player, _box, 0, _first] call acrex_racks_fnc_mountRadioServer;
        ["first radio mounted", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["it has the ground spike's antenna", [_first, "ACRE_243CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna, [_first] call autotest_racks_fnc_antennas] call autotest_fnc_check;
        [player, _box, 1, _second] call acrex_racks_fnc_mountRadioServer;
        ["second radio mounted", [_box, 1, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["it has it too", [_second, "ACRE_243CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna, [_second] call autotest_racks_fnc_antennas] call autotest_fnc_check;
        ["ACRE2's mark: the first one", toLower (call _mark), _first] call autotest_fnc_checkEqual;

        private _after = "";
        isNil { [player, _box, 0, _first] call acrex_racks_fnc_takeRadioServer; _after = toLower (call _mark) };
        ["first one out: the mark goes to the second in the same moment", _after, _second] call autotest_fnc_checkEqual;
        [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState;
        ["the first one has its own antenna again", [[_first, "ACRE_100CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna, [_first] call acrex_racks_fnc_getRadioAntenna], [true, objNull]] call autotest_fnc_checkEqual;
        ["the second one still the ground spike's", [_second] call autotest_racks_fnc_antennas, ["ACRE_243CM_VHF_TNC"]] call autotest_fnc_checkEqual;
        [player, _box, 1, _second] call acrex_racks_fnc_takeRadioServer;
        [_box, 1, EMPTY, 5] call autotest_racks_fnc_waitState;
        uiSleep 1.5;
        ["both out: still connected, without a mark", [[_box, _spike] call autotest_racks_fnc_connection, call _mark], [[true, true, true], ""]] call autotest_fnc_checkEqual;

        [_box] call acrex_racks_fnc_disconnectServer;
        ["disconnected: everything free", [_box, _spike, 1] call autotest_racks_fnc_waitFree] call autotest_fnc_check;
        ["ACRE2's action is offered again", call _fnc_offered] call autotest_fnc_check;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["All five radios get the ground spike's antenna, also those whose plug doesn't fit, and their own back", {
        private _box = [[["slots", 1]]] call autotest_racks_fnc_box;
        private _spike = [6] call autotest_racks_fnc_spike;
        ["connected, empty", [_box, _spike] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        {
            _x params ["_class", "", "_own"];
            private _radio = [_class] call autotest_racks_fnc_newRadio;
            [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
            [_class + ": mounted", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
            [_class + ": the ground spike's antenna", [_radio, "ACRE_243CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna, [_radio] call autotest_racks_fnc_antennas] call autotest_fnc_check;
            // its own again in the same moment: whatever happens to the player after that
            private _after = [];
            isNil { [player, _box, 0, _radio] call acrex_racks_fnc_takeRadioServer; _after = [[_radio] call acrex_racks_fnc_getRadioAntenna, (([_radio] call acre_sys_components_fnc_getAllConnectedComponents) select { (_x select 0) == 0 }) apply { (_x select 1) select 0 }] };
            [_class + ": taken out, its own in the same moment", _after, [objNull, [_own]]] call autotest_fnc_checkEqual;
            [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState;
            player removeItem _radio;
        } forEach RADIOS;

        // the two whose plug doesn't fit, when the antenna is destroyed while they are in the rack
        {
            _x params ["_class", "", "_own"];
            if !(_class in ["ACRE_PRC77", "ACRE_SEM70"]) then { continue };
            private _radio = [_class] call autotest_racks_fnc_newRadio;
            private _other = [6, 3] call autotest_racks_fnc_spike;
            [_box] call acrex_racks_fnc_disconnectServer;
            [_class + ": connected to another one", [_box, _other] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
            [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
            [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState;
            [_class + ": has its antenna", [_radio, "ACRE_243CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna] call autotest_fnc_check;
            _other setDamage [1, false];
            [_class + ": antenna destroyed, its own within 5 s", [_radio, _own] call autotest_racks_fnc_waitAntenna, [_radio] call autotest_racks_fnc_antennas] call autotest_fnc_check;
            [player, _box, 0, _radio] call acrex_racks_fnc_takeRadioServer;
            [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState;
            player removeItem _radio;
            deleteVehicle _other;
        } forEach RADIOS;
        [_box] call autotest_racks_fnc_clean;
    }, 120],

    ["Built-in speaker: what ACRE2 is told for all five radios, on, louder, off, in Relay Mode, with a closed lid, taken out", {
        private _box = [[["slots", 2], ["speaker", "none in the model"]]] call autotest_racks_fnc_box;
        private _fnc_asked = {
            params ["_radio"];
            private _answers = [];
            isNil { _answers = [[_radio, "isExternalAudio"] call acre_sys_data_fnc_dataEvent, [_radio, "getVolume"] call acre_sys_data_fnc_dataEvent, [_radio, "getExternalAudioPosition"] call acre_sys_data_fnc_physicalEvent] };
            _answers
        };
        private _fnc_is = { params ["_radio", "_on", "_volume"]; ([_radio] call _fnc_asked) params ["_isOn", "_loud"]; _isOn isEqualTo _on && { abs (_loud - _volume ^ 3) < 0.001 } };
        ["off at the start, 60 %", [_box] call acrex_racks_fnc_getSpeaker, [false, 0.6]] call autotest_fnc_checkEqual;
        private _hand = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _handBefore = ([_hand] call _fnc_asked) select [0, 2];
        {
            _x params ["_class"];
            private _radio = [_class] call autotest_racks_fnc_newRadio;
            private _before = ([_radio] call _fnc_asked) select [0, 2];
            [_box, 0, false] call acrex_racks_fnc_setSpeaker;
            [_box, 0, 0.6] call acrex_racks_fnc_setSpeaker;
            [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
            [_class + ": mounted", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
            [_class + ": speaker off, as without the mod", ([_radio] call _fnc_asked) select [0, 2], _before] call autotest_fnc_checkEqual;
            [player, _box, 0, true] call acrex_racks_fnc_setSpeakerServer;
            [_class + ": on, at 60 %", [_radio, true, 0.6] call _fnc_is, [_radio] call _fnc_asked] call autotest_fnc_check;
            [_class + ": the sound comes from the rack", (([_radio] call _fnc_asked) select 2) distance getPosWorld _box < 0.1] call autotest_fnc_check;
            [player, _box, 0, 1] call acrex_racks_fnc_setSpeakerServer;
            [_class + ": at 100 %", [_radio, true, 1] call _fnc_is] call autotest_fnc_check;
            // ACRE2 collects the radios near a listener like this when somebody starts to transmit
            private _near = ([getPosASL player, 50] call acre_sys_radio_fnc_nearRadios) select { [_x, "isExternalAudio"] call acre_sys_data_fnc_dataEvent };
            [_class + ": ACRE2 finds it as the only speaker nearby", _near apply { toLower _x }, [_radio]] call autotest_fnc_checkEqual;
            [_box, 0, "relay"] call acrex_racks_fnc_setMode;
            [_class + ": silent in Relay Mode", ([_radio] call _fnc_asked) select [0, 2], _before] call autotest_fnc_checkEqual;
            [_box, 0, "operator"] call acrex_racks_fnc_setMode;
            [_box, false] call acrex_racks_fnc_setOpen;
            [_class + ": plays on with a closed lid, but can't be switched", [[_radio, true, 1] call _fnc_is, [player, _box, 0, false] call acrex_racks_fnc_setSpeakerServer], [true, false]] call autotest_fnc_checkEqual;
            [_box, true] call acrex_racks_fnc_setOpen;
            private _taken = [];
            isNil { [player, _box, 0, _radio] call acrex_racks_fnc_takeRadioServer; _taken = ([_radio] call _fnc_asked) select [0, 2] };
            [_class + ": taken out, as before in the same moment", _taken, _before] call autotest_fnc_checkEqual;
            [_class + ": the speaker stays switched on for the next one", [_box] call acrex_racks_fnc_getSpeaker, [true, 1]] call autotest_fnc_checkEqual;
            [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState;
            [{ _this in ((items player) apply { toLower _x }) }, 5, _radio] call autotest_fnc_waitFor;
            player removeItem _radio;
        } forEach RADIOS;
        ["a radio in the hand was never touched", [([_hand] call _fnc_asked) select [0, 2], _hand in acrex_racks_speakerRadios], [_handBefore, false]] call autotest_fnc_checkEqual;

        // two in one rack, each on its own; deleted while they play
        private _radios = [["ACRE_PRC148"] call autotest_racks_fnc_newRadio, ["ACRE_PRC117F"] call autotest_racks_fnc_newRadio];
        { [player, _box, _forEachIndex, _x] call acrex_racks_fnc_mountRadioServer; [_box, _forEachIndex, MOUNTED, 15] call autotest_racks_fnc_waitState } forEach _radios;
        [_box, 1, true] call acrex_racks_fnc_setSpeaker;
        [_box, 1, 0.2] call acrex_racks_fnc_setSpeaker;
        ["two slots: each its own volume", [[_radios select 0, true, 1] call _fnc_is, [_radios select 1, true, 0.2] call _fnc_is], [true, true]] call autotest_fnc_checkEqual;
        private _menu = [];
        isNil { _menu = ([_box, player, 1] call acrex_racks_fnc_slotActions) apply { (_x select 0) select [0, 2] } };
        ["menu: switch off, and the volume", [["acrex_racks_speaker", localize "STR_acrex_racks_speakerOff"] in _menu, _menu findIf { (_x select 0) isEqualTo "acrex_racks_speakerVolume" && { "20 %" in (_x select 1) } } != -1], [true, true]] call autotest_fnc_checkEqual;
        private _start = diag_tickTime;
        for "_i" from 1 to 2000 do { [_hand, "isExternalAudio"] call acre_sys_data_fnc_dataEvent };
        private _other = (diag_tickTime - _start) * 1e6 / 2000;
        _start = diag_tickTime;
        private _playing = _radios select 0;
        for "_i" from 1 to 2000 do { [_playing, "isExternalAudio"] call acre_sys_data_fnc_dataEvent };
        [format ["microseconds per question whether it is on a speaker: %1 in the hand, %2 in the rack", _other toFixed 1, ((diag_tickTime - _start) * 1e6 / 2000) toFixed 1]] call autotest_fnc_log;
        deleteVehicle _box;
        uiSleep 1;
        ["deleted: nothing plays any more", count acrex_racks_speakerRadios, 0] call autotest_fnc_checkEqual;

        private _without = [[["slots", 1]]] call autotest_racks_fnc_box;
        ["a rack without a speaker: none to switch", [[_without] call acrex_racks_fnc_getSpeaker, [_without, 0, true] call acrex_racks_fnc_setSpeaker], [[], false]] call autotest_fnc_checkEqual;
        [_without] call autotest_racks_fnc_clean;

        // an ACRE2 that can't play them: nothing to switch, nothing in the menu
        private _box2 = [[["slots", 1], ["speaker", "none in the model"]]] call autotest_racks_fnc_box;
        private _last = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _box2, 0, _last] call acrex_racks_fnc_mountRadioServer;
        [_box2, 0, MOUNTED, 10] call autotest_racks_fnc_waitState;
        private _fnc_offered = { private _offered = false; isNil { _offered = (([_box2, player, 0] call acrex_racks_fnc_slotActions) findIf { "acrex_racks_speaker" in ((_x select 0) select 0) }) != -1 }; _offered };
        private _with = call _fnc_offered;
        acrex_racks_hasSpeakers = false;
        ["ACRE2 can't play it: not in the menu, not to switch", [_with, call _fnc_offered, [_box2, 0, true] call acrex_racks_fnc_setSpeaker], [true, false, false]] call autotest_fnc_checkEqual;
        acrex_racks_hasSpeakers = true;
        [_box2] call autotest_racks_fnc_clean;
    }, 180],

    ["Zeus: the window shows what the rack has, only changes are sent and applied, a replaced radio is gone", {
        private _box = [[["slots", 2], ["speaker", "none in the model"], ["name", "Alpha"], ["allowedRadios", ["ACRE_PRC152", "ACRE_PRC148", "ACRE_PRC77"]]]] call autotest_racks_fnc_box;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
        ["mounted", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;

        // who isn't Zeus
        ["refused for a player who is no Zeus", [[player, _box, [["name", -1, "Bravo"], ["radio", 0, ""]]] call acrex_racks_fnc_editServer, [_box] call acrex_racks_fnc_getName, ([_box] call acrex_racks_fnc_getRadios) select 0], [false, "Alpha", _radio]] call autotest_fnc_checkEqual;
        private _group = createGroup sideLogic;
        private _curator = _group createUnit ["ModuleCurator_F", [0, 0, 0], [], 0, "NONE"];
        player assignCurator _curator;
        ["the player is Zeus now", [{ (getAssignedCuratorUnit _this) isEqualTo player }, 10, _curator] call autotest_fnc_waitFor] call autotest_fnc_check;

        // unchanged and cancelled
        ([_box] call autotest_racks_fnc_zeusWindow) params ["_opened", "_lines", "_controls", "_sent"];
        ["the window opens, one control per value", [_opened, _controls], [true, count _lines]] call autotest_fnc_checkEqual;
        private _keys = _lines apply { [_x select 0, _x select 1] };
        ["its values: five per slot, then the rack's", _keys, [["radio", 0], ["channel", 0], ["mode", 0], ["speaker", 0], ["volume", 0], ["radio", 1], ["channel", 1], ["mode", 1], ["speaker", 1], ["volume", 1], ["name", -1], ["antenna", -1], ["relayForwarding", -1]]] call autotest_fnc_checkEqual;
        ["what they are now", ((_lines apply { _x select 4 }) select [0, 1]) + ((_lines apply { _x select 4 }) select [2, 4]) + ((_lines apply { _x select 4 }) select [10, 3]), ["ACRE_PRC152", "operator", false, 0.6, "", "Alpha", false, "simple"]] call autotest_fnc_checkEqual;
        ["only the radios that fit, and none", ((_lines select 0) select 3) apply { _x select 0 }, ["", "ACRE_PRC152", "ACRE_PRC148", "ACRE_PRC77"]] call autotest_fnc_checkEqual;
        ["OK without a change: nothing is sent", _sent, []] call autotest_fnc_checkEqual;
        ["Cancel with a change: nothing is sent", ([_box, [["name", -1, "Bravo"]], {}, 2] call autotest_racks_fnc_zeusWindow) select 3, []] call autotest_fnc_checkEqual;
        private _plain = [[["slots", 1]], 2] call autotest_racks_fnc_box;
        ["a rack without a speaker has no lines for it", (([_plain] call acrex_racks_fnc_getEditLines) apply { _x select 0 }) arrayIntersect ["speaker", "volume"], []] call autotest_fnc_checkEqual;
        deleteVehicle _plain;

        // everything at once, with a closed lid and the radio in use
        private _spike = createVehicle ["vhf30108Item", ORIGIN vectorAdd [5, 5, 0], [], 0, "CAN_COLLIDE"];
        isNil { [_box, player, _radio] call acre_sys_rack_fnc_startUsingMountedRadio };
        ["the player uses the radio", (ACRE_ACCESSIBLE_RACK_RADIOS findIf { _x == _radio }) != -1] call autotest_fnc_check;
        [_box, false] call acrex_racks_fnc_setOpen;
        _sent = ([_box, [["radio", 0, "ACRE_PRC148"], ["channel", 0, "4"], ["speaker", 0, true], ["volume", 0, 0.8], ["radio", 1, "ACRE_PRC152"], ["channel", 1, "7"], ["mode", 1, "relay"], ["name", -1, "Bravo"], ["antenna", -1, true], ["relayForwarding", -1, "tuned"]]] call autotest_racks_fnc_zeusWindow) select 3;
        ["ten changes are sent", count _sent, 10, _sent] call autotest_fnc_checkEqual;
        ["nobody uses the old radio any more", (ACRE_ACCESSIBLE_RACK_RADIOS + ACRE_HEARABLE_RACK_RADIOS) findIf { _x == _radio }, -1] call autotest_fnc_checkEqual;
        ["both slots get their radios", [[_box, 0, MOUNTED, 30] call autotest_racks_fnc_waitState, [_box, 1, MOUNTED, 30] call autotest_racks_fnc_waitState], [true, true]] call autotest_fnc_checkEqual;
        private _radios = [_box] call acrex_racks_fnc_getRadios;
        ["the right ones", _radios apply { [_x] call acrex_racks_fnc_getRadioClass }, ["ACRE_PRC148", "ACRE_PRC152"]] call autotest_fnc_checkEqual;
        ["on their channels within 30 s", [{ (_this apply { [_x] call acre_api_fnc_getRadioChannel }) isEqualTo [4, 7] }, 30, _radios] call autotest_fnc_waitFor, _radios apply { [_x] call acre_api_fnc_getRadioChannel }] call autotest_fnc_check;
        ["modes, speaker, name", [[_box, 0] call acrex_racks_fnc_getMode, [_box, 1] call acrex_racks_fnc_getMode, [_box, 0] call acrex_racks_fnc_getSpeaker, [_box] call acrex_racks_fnc_getName], ["operator", "relay", [true, 0.8], "Bravo"]] call autotest_fnc_checkEqual;
        ["connected to the ground spike", [_box] call acrex_racks_fnc_getExternalAntenna, _spike] call autotest_fnc_checkEqual;
        private _relay = ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _box }) param [0, createHashMap];
        ["as a relay it is Tuned", _relay getOrDefault ["mode", ""], "tuned"] call autotest_fnc_checkEqual;
        ["the player got neither the old radio nor a new one", items player select { ([_x] call acrex_racks_fnc_getRadioClass) isNotEqualTo "" }, []] call autotest_fnc_checkEqual;
        ["it doesn't lie on the ground either", nearestObjects [_box, ["GroundWeaponHolder", "WeaponHolderSimulated"], 10], []] call autotest_fnc_checkEqual;

        // somebody changes something while the window is open
        _sent = ([_box, [["volume", 0, 0.4]], { [_box, "Charlie"] call acrex_racks_fnc_setName; [_box, 0, "relay"] call acrex_racks_fnc_setMode }] call autotest_racks_fnc_zeusWindow) select 3;
        ["only the own change is sent, the other ones stay", [_sent, [_box] call acrex_racks_fnc_getName, [_box, 0] call acrex_racks_fnc_getMode, [_box, 0] call acrex_racks_fnc_getSpeaker], [[["volume", 0, 0.4]], "Charlie", "relay", [true, 0.4]]] call autotest_fnc_checkEqual;

        // what isn't possible is left out, the rest is done
        ["a radio that doesn't fit, and a PRC-77 can't relay", [
            [player, _box, [["radio", 0, "ACRE_SEM70"], ["name", -1, "Delta"]]] call acrex_racks_fnc_editServer,
            ([_box] call acrex_racks_fnc_getRadios) isEqualTo _radios, [_box] call acrex_racks_fnc_getName
        ], [false, true, "Delta"]] call autotest_fnc_checkEqual;

        // taken out and disconnected
        ["radio 2 away, antenna disconnected", [player, _box, [["radio", 1, ""], ["antenna", -1, false]]] call acrex_racks_fnc_editServer] call autotest_fnc_check;
        ["slot 2 is empty", [_box, 1, EMPTY, 5] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["the other one stays, no antenna, the ground spike is free", [([_box] call acrex_racks_fnc_getRadios), isNull ([_box] call acrex_racks_fnc_getExternalAntenna), [_spike] call acrex_racks_fnc_isAntennaFree], [[_radios select 0, ""], true, true]] call autotest_fnc_checkEqual;
        deleteVehicle _spike;
        uiSleep 0.5;
        ["no antenna in reach: refused", [player, _box, [["antenna", -1, true]]] call acrex_racks_fnc_editServer, false] call autotest_fnc_checkEqual;

        // the module: on the rack, beside it, too far away
        private _fnc_module = {
            params ["_distance", "_attached"];
            private _logic = _group createUnit ["Logic", (getPosATL _box) vectorAdd [_distance, 0, 0], [], 0, "CAN_COLLIDE"];
            if (_attached) then { _logic attachTo [_box, [0, 0, 0]] } else { _logic setPosATL ((getPosATL _box) vectorAdd [_distance, 0, 0]) };
            [_logic, [], true] call acrex_racks_fnc_moduleEdit;
            uiSleep 0.5;
            private _answer = [];
            isNil {
                private _display = uiNamespace getVariable ["acrex_racks_editDisplay", displayNull];
                _answer = [isNull _logic, if (isNull _display) then { objNull } else { _display getVariable ["acrex_racks_object", objNull] }];
                _display closeDisplay 2;
            };
            uiSleep 0.3;
            _answer
        };
        ["module on the rack", [0, true] call _fnc_module, [true, _box]] call autotest_fnc_checkEqual;
        ["module 2 m beside it", [2, false] call _fnc_module, [true, _box]] call autotest_fnc_checkEqual;
        ["module 8 m away: no window", [8, false] call _fnc_module, [true, objNull]] call autotest_fnc_checkEqual;
        private _cfg = configFile >> "CfgVehicles" >> "acrex_racks_moduleEdit";
        ["in Zeus, not in 3DEN", [getNumber (_cfg >> "scope"), getNumber (_cfg >> "scopeCurator"), "acrex_racks_moduleEdit" in getArray (configFile >> "CfgPatches" >> "acrex_racks" >> "units")], [1, 2, true]] call autotest_fnc_checkEqual;

        unassignCurator _curator;
        deleteVehicle _curator;
        [_box] call autotest_racks_fnc_clean;
    }, 200],

    ["Nobody talks over a radio in Relay Mode, in Radio Operator Mode as before", {
        private _box = [[["slots", 2]]] call autotest_racks_fnc_box;
        private _first = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _second = ["ACRE_PRC148"] call autotest_racks_fnc_newRadio;
        [_box, 1, "relay"] call acrex_racks_fnc_setMode;
        { [player, _box, _forEachIndex, _x] call acrex_racks_fnc_mountRadioServer; [_box, _forEachIndex, MOUNTED, 15] call autotest_racks_fnc_waitState } forEach [_first, _second];
        private _fnc_can = { [_first, _second] apply { [_x] call autotest_racks_fnc_accessible } };
        ["only the one in Radio Operator Mode can be used", call _fnc_can, [true, false]] call autotest_fnc_checkEqual;
        private _fnc_names = { private _slot = _this; private _menu = []; isNil { _menu = [_box, player, _slot] call acrex_racks_fnc_slotActions }; _menu apply { (_x select 0) select 0 } };
        private _fnc_in = { private _names = _this call _fnc_names; ["acre_sys_rack_mountedRadio", "acre_sys_rack_useMountedRadio", "acrex_racks_switchMode"] apply { _x in _names } };
        ["menu: both can be opened and switched, only the first one used", [0, 1] apply { _x call _fnc_in }, [[true, true, true], [true, false, true]]] call autotest_fnc_checkEqual;

        private _fnc_used = { private _radio = _this; (ACRE_ACCESSIBLE_RACK_RADIOS + ACRE_HEARABLE_RACK_RADIOS) findIf { _x == _radio } != -1 };
        isNil { [_box, player, _first] call acre_sys_rack_fnc_startUsingMountedRadio };
        uiSleep 2.5;
        ["in use for 2.5 s", _first call _fnc_used] call autotest_fnc_check;
        private _after = true;
        isNil { [_box, 0, "relay"] call acrex_racks_fnc_setMode; _after = _first call _fnc_used };
        ["switched to Relay Mode while in use: the use ends in the same moment", [_after, call _fnc_can], [false, [false, false]]] call autotest_fnc_checkEqual;
        // as the menu opens it, with nobody allowed to use it
        isNil { [_first] call acre_sys_radio_fnc_openRadio };
        private _opened = [{ dialog }, 3] call autotest_fnc_waitFor;
        uiSleep 2.5;
        ["its window opens, and stays open for 2.5 s", [_opened, dialog], [true, true]] call autotest_fnc_checkEqual;
        closeDialog 0;
        ["and that doesn't make it usable", [_first call _fnc_used, call _fnc_can], [false, [false, false]]] call autotest_fnc_checkEqual;
        private _channel = ([_first] call acre_api_fnc_getRadioChannel) + 1;
        [_first, _channel] call acre_api_fnc_setRadioChannel;
        ["its channel can still be changed", [{ ([_this select 0] call acre_api_fnc_getRadioChannel) == (_this select 1) }, 3, [_first, _channel]] call autotest_fnc_waitFor] call autotest_fnc_check;
        [_box, false] call acrex_racks_fnc_setOpen;
        ["closed: still none", call _fnc_can, [false, false]] call autotest_fnc_checkEqual;
        [_box, true] call acrex_racks_fnc_setOpen;
        { [_box, _x, "operator"] call acrex_racks_fnc_setMode } forEach [0, 1];
        ["both back in Radio Operator Mode: both can be used", call _fnc_can, [true, true]] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["A radio leaves the rack while a player uses it: the use ends in the same moment, its name can be shown", {
        private _box = [[["slots", 1]]] call autotest_racks_fnc_box;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
        ["mounted", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        private _fnc_used = { (ACRE_ACCESSIBLE_RACK_RADIOS + ACRE_HEARABLE_RACK_RADIOS) findIf { _x == _radio } != -1 };
        isNil { [_box, player, _radio] call acre_sys_rack_fnc_startUsingMountedRadio };
        ["the player uses it", call _fnc_used] call autotest_fnc_check;
        private _after = true;
        private _name = "";
        isNil {
            [player, _box, 0, _radio] call acrex_racks_fnc_takeRadioServer;
            _after = call _fnc_used;
            // a script error here before: ACRE2 looked for the rack of a radio that was in none
            _name = [_radio] call acre_sys_core_fnc_getDescriptiveName;
        };
        ["taken out: not used any more in the same moment", _after, false] call autotest_fnc_checkEqual;
        ["its name is that of the radio", "152" in _name, _name] call autotest_fnc_check;
        ["the player still has an active radio, or none, but not an undefined one", !isNil "ACRE_ACTIVE_RADIO"] call autotest_fnc_check;
        [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState;
        ["the radio is with the player", [{ _this in ((items player) apply { toLower _x }) }, 5, _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
        [_box] call autotest_racks_fnc_clean;
    }, 60],

    ["What a rack tells the relay: radios in Relay Mode with their antenna, internal where ACRE2 has it", {
        private _box = [[["slots", 2]]] call autotest_racks_fnc_box;
        private _fnc_relays = { [_box] call acrex_racks_fnc_getRelayRadios };
        ["empty: nothing", call _fnc_relays, []] call autotest_fnc_checkEqual;
        {
            _x params ["_class", "", "_own"];
            private _radio = [_class] call autotest_racks_fnc_newRadio;
            ["its own antenna from the config: " + _class, [_radio] call acrex_racks_fnc_getOwnAntenna, _own] call autotest_fnc_checkEqual;
            [_box, 0, "relay"] call acrex_racks_fnc_setMode;
            isNil { [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer };
            [_class + ": nothing while it is being mounted", [(((_box getVariable "acrex_racks_slots") select 0) select 2) != MOUNTED, call _fnc_relays], [true, []]] call autotest_fnc_checkEqual;
            [_class + ": mounted", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
            private _entry = (call _fnc_relays) param [0, []];
            [_class + ": radio, its own antenna, not an external one", [count (call _fnc_relays), _entry param [0, ""], _entry param [1, ""], _entry param [4, player]], [1, _radio, _own, objNull]] call autotest_fnc_checkEqual;
            // ACRE2 looks up once a second where a radio is
            [{ ([_this select 0] call acre_sys_radio_fnc_getRadioObject) isEqualTo (_this select 1) }, 5, [_radio, _box]] call autotest_fnc_waitFor;
            private _acre = [];
            isNil { _acre = ([_radio] call acre_sys_components_fnc_findAntenna) param [0, []] };
            [_class + ": tip and direction as ACRE2 has them", (_acre param [2, [0, 0, 0]]) vectorDistance (_entry param [2, [9, 9, 9]]) < 0.01 && { (_acre param [3, [0, 0, 0]]) vectorDistance (_entry param [3, [9, 9, 9]]) < 0.01 }, [_acre, _entry]] call autotest_fnc_check;
            [_box, 0, "operator"] call acrex_racks_fnc_setMode;
            [_class + ": nothing in Radio Operator Mode", call _fnc_relays, []] call autotest_fnc_checkEqual;
            private _taking = [];
            [_box, 0, "relay"] call acrex_racks_fnc_setMode;
            isNil { [player, _box, 0, _radio] call acrex_racks_fnc_takeRadioServer; _taking = call _fnc_relays };
            [_class + ": nothing while it is being taken out", _taking, []] call autotest_fnc_checkEqual;
            [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState;
            player removeItem _radio;
        } forEach RADIOS;

        // two radios, one of them in Relay Mode, then with a ground spike
        private _first = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _second = ["ACRE_PRC117F"] call autotest_racks_fnc_newRadio;
        { [player, _box, _forEachIndex, _x] call acrex_racks_fnc_mountRadioServer; [_box, _forEachIndex, MOUNTED, 15] call autotest_racks_fnc_waitState } forEach [_first, _second];
        [_box, 0, "operator"] call acrex_racks_fnc_setMode;
        [_box, 1, "relay"] call acrex_racks_fnc_setMode;
        private _fnc_short = { (call _fnc_relays) apply { [_x select 0, _x select 1, _x select 4] } };
        ["two radios: only the one in Relay Mode", call _fnc_short, [[_second, "ACRE_123CM_VHF_TNC", objNull]]] call autotest_fnc_checkEqual;
        [_box, 0, "relay"] call acrex_racks_fnc_setMode;
        ["both, each with its own antenna", call _fnc_short, [[_first, "ACRE_100CM_VHF_TNC", objNull], [_second, "ACRE_123CM_VHF_TNC", objNull]]] call autotest_fnc_checkEqual;
        private _spike = [6, 0, "vhf30108Item"] call autotest_racks_fnc_spike;
        [_box, _spike] call acrex_racks_fnc_connectServer;
        { [_x, "ACRE_643CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna } forEach [_first, _second];
        ["ground spike with mast: both over that", call _fnc_short, [[_first, "ACRE_643CM_VHF_TNC", _spike], [_second, "ACRE_643CM_VHF_TNC", _spike]]] call autotest_fnc_checkEqual;
        private _tip = ((call _fnc_relays) param [0, []]) param [2, [0, 0, 0]];
        ["its tip 6.43 m above the ground spike", _tip vectorDistance (getPosASL _spike vectorAdd [0, 0, 6.43]) < 0.01, [_tip, getPosASL _spike]] call autotest_fnc_check;
        [_box] call acrex_racks_fnc_disconnectServer;
        ["disconnected: the own ones again", call _fnc_short, [[_first, "ACRE_100CM_VHF_TNC", objNull], [_second, "ACRE_123CM_VHF_TNC", objNull]]] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 180],

    ["A rack as a relay: only the slots in Relay Mode, all its radios stay out as sender and receiver", {
        private _box = [[["slots", 2]]] call autotest_racks_fnc_box;
        private _fnc_relay = { ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _box }) param [0, createHashMap] };
        ["in Radio Operator Mode: no relay", count (call _fnc_relay), 0] call autotest_fnc_checkEqual;
        [_box, 1, "relay"] call acrex_racks_fnc_setMode;
        private _relay = call _fnc_relay;
        ["a slot in Relay Mode: a relay by itself, Simple, with the rack's name", [_relay getOrDefault ["active", false], _relay getOrDefault ["mode", ""], _relay getOrDefault ["name", ""]], [true, "simple", [_box] call acrex_racks_fnc_getName]] call autotest_fnc_checkEqual;
        private _fnc_radios = { [_relay] call acrex_relay_fnc_getRelayRadios };
        private _fnc_usable = { params [["_rx", ""], ["_tx", ""]]; [_relay, _rx, _tx] call acrex_relay_fnc_isRelayUsable };
        ["empty: doesn't work", [call _fnc_radios, [] call _fnc_usable], [[], false]] call autotest_fnc_checkEqual;

        private _first = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _second = ["ACRE_PRC117F"] call autotest_racks_fnc_newRadio;
        { [player, _box, _forEachIndex, _x] call acrex_racks_fnc_mountRadioServer; [_box, _forEachIndex, MOUNTED, 15] call autotest_racks_fnc_waitState } forEach [_first, _second];
        private _fnc_wait = { [{ ([_this select 0] call acrex_relay_fnc_getRelayRadios) isEqualTo (_this select 1) }, 3, [_relay, _this]] call autotest_fnc_waitFor };
        ["only the second slot relays", [_second] call _fnc_wait, call _fnc_radios] call autotest_fnc_check;
        ["it works without a ground spike", [] call _fnc_usable] call autotest_fnc_check;
        ["neither of its radios is relayed, as receiver or sender", [[_first], [_second], ["", _first], ["", _second]] apply { _x call _fnc_usable }, [false, false, false, false]] call autotest_fnc_checkEqual;
        private _fnc_antenna = { ([_relay, _this] call acrex_relay_fnc_getRelayAntenna) select 2 };
        [_box, 0, "relay"] call acrex_racks_fnc_setMode;
        ["first slot in Relay Mode too: both within 3 s", [_first, _second] call _fnc_wait, call _fnc_radios] call autotest_fnc_check;
        ["each has its own antenna", [_first, _second] apply { _x call _fnc_antenna }, ["ACRE_100CM_VHF_TNC", "ACRE_123CM_VHF_TNC"]] call autotest_fnc_checkEqual;
        [_box, 1, "operator"] call acrex_racks_fnc_setMode;
        ["second slot back: only the first one within 3 s", [_first] call _fnc_wait, call _fnc_radios] call autotest_fnc_check;
        private _fnc_findings = { [0, 1, 2, 3] apply { [_box, _x] call acrex_relay_fnc_getRelayFindings } };
        private _findings = call _fnc_findings;
        ["Check relay: all fine, the internal antenna is a hint", [_findings apply { _x select 0 }, (_findings select 2) select 1], [[true, true, true, true], format [localize "STR_acrex_relay_finding_internalAntenna", getText (configFile >> "CfgAcreComponents" >> "ACRE_100CM_VHF_TNC" >> "shortName"), 1]]] call autotest_fnc_checkEqual;
        [_box, 0, "operator"] call acrex_racks_fnc_setMode;
        uiSleep 0.3;
        _findings = call _fnc_findings;
        ["Check relay in Radio Operator Mode: radio and antenna are fine, the relay is off", [_findings apply { _x select 0 }, (_findings select 3) select 1], [[true, true, true, false], localize "STR_acrex_relay_finding_inactive"]] call autotest_fnc_checkEqual;
        [_box, 0, "relay"] call acrex_racks_fnc_setMode;
        [_first] call _fnc_wait;
        [_first, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
        ["switched off: doesn't work", [{ !([_this, "", ""] call acrex_relay_fnc_isRelayUsable) }, 3, _relay] call autotest_fnc_waitFor] call autotest_fnc_check;

        // moved in every frame, as when it is carried, with a slot event each time: the rack isn't asked more than every 0.2 s
        private _times = [];
        private _place = getPosASL _box;
        private _end = diag_tickTime + 2;
        private _frames = 0;
        while { diag_tickTime < _end } do {
            isNil {
                _frames = _frames + 1;
                _box setPosASL (_place vectorAdd [0, 2 * (_frames mod 2), 0]);
                ["acrex_racks_slotChanged", [_box, 0, _first, MOUNTED]] call CBA_fnc_localEvent;
                call _fnc_radios;
                _times pushBackUnique ((_box getVariable ["acrex_relay_rackCache", [0]]) select 0);
            };
            uiSleep 0.01;
        };
        [format ["asked %1 times in 2 s and %2 rounds", count _times, _frames]] call autotest_fnc_log;
        ["something that keeps changing: asked at most every 0.2 s", count _times <= 11, count _times] call autotest_fnc_check;
        [_box] call acrex_relay_fnc_removeRelay;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["Rack with ACRE2's vehicle antenna: a relay takes the external one, unless its tip is more than 2 m lower", {
        private _box = [[["slots", 1], ["antenna", "rack"], ["modes", ["relay"]]]] call autotest_racks_fnc_box;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
        ["mounted", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        private _fnc_entry = { ([_box] call acrex_racks_fnc_getRelayRadios) param [0, ["", "", [0, 0, 0], [0, 0, 0], player]] };
        ["without an external one: the vehicle antenna", [{ ((call _this) select 1) == "ACRE_270CM_VEH_BNC" }, 5, _fnc_entry] call autotest_fnc_waitFor, call _fnc_entry] call autotest_fnc_check;
        private _height = ((call _fnc_entry) select 2) select 2;
        private _spike = [6] call autotest_racks_fnc_spike;
        [_box, _spike] call acrex_racks_fnc_connectServer;
        [{ !isNull ([_this] call acrex_racks_fnc_getRadioAntenna) }, 5, _radio] call autotest_fnc_waitFor;
        {
            _x params ["_title", "_below", "_external"];
            // its tip this much below that of the vehicle antenna
            _spike setPosASL [(getPosASL _spike) select 0, (getPosASL _spike) select 1, _height - 2.43 - _below];
            private _entry = call _fnc_entry;
            [_title, [_entry select 1, _entry select 4], [["ACRE_270CM_VEH_BNC", objNull], ["ACRE_243CM_VHF_TNC", _spike]] select _external] call autotest_fnc_checkEqual;
        } forEach [["external 1 m higher: that one", -1, true], ["external 1.9 m lower: that one", 1.9, true], ["external 2.1 m lower: the vehicle antenna", 2.1, false]];
        [_box] call autotest_racks_fnc_clean;
    }, 60],

    ["Reach: 10 m, or what the housing says; the list shows kind, distance and direction", {
        ["desk station: 20 m in the config", getNumber (configFile >> "CfgVehicles" >> "acrex_housings_desk_station" >> "acrex_racks_reach"), 20] call autotest_fnc_checkEqual;
        private _near = [[["slots", 1]]] call autotest_racks_fnc_box;
        // straight east of both boxes
        private _spike = [17] call autotest_racks_fnc_spike;
        ["10 m: 15 m is too far, not offered and refused", [[_near] call acrex_racks_fnc_getReach, [_near] call acrex_racks_fnc_canConnect, [_near, _spike] call acrex_racks_fnc_connectServer], [10, false, false]] call autotest_fnc_checkEqual;
        deleteVehicle _near;
        private _far = [[["slots", 1], ["reach", 20]]] call autotest_racks_fnc_box;
        ["20 m: offered", [[_far] call acrex_racks_fnc_getReach, [_far] call acrex_racks_fnc_canConnect], [20, true]] call autotest_fnc_checkEqual;
        private _names = ([_far] call acrex_racks_fnc_connectChildren) apply { (_x select 0) select 1 };
        ["the list", _names, [format ["%1 (15 m, %2)", localize "STR_acrex_racks_groundSpike", (localize "STR_acrex_racks_directions" splitString ",") select 2]]] call autotest_fnc_checkEqual;
        ["connected", [_far, _spike] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        uiSleep 4;
        ["still connected after 4 s, with a cable of 15 to 18 m", [[_far, _spike] call autotest_racks_fnc_connection, ropeLength ((_far getVariable ["acrex_racks_cable", [objNull]]) select 0)] call {
            params ["_connection", "_length"];
            _connection isEqualTo [true, true, true] && { _length > 15 } && { _length < 18 }
        }, ropeLength ((_far getVariable ["acrex_racks_cable", [objNull]]) select 0)] call autotest_fnc_check;
        [_far] call autotest_racks_fnc_clean;
    }, 60],

    ["The connection ends: antenna destroyed, antenna or rack too far away, with and without a radio", {
        {
            private _radio = _x;
            private _title = ["empty rack", "with a radio"] select (_radio isNotEqualTo "");
            private _box = [[["slots", 1]]] call autotest_racks_fnc_box;
            if (_radio isNotEqualTo "") then {
                _radio = [_radio] call autotest_racks_fnc_newRadio;
                [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
                [_title + ": mounted", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
            };
            private _place = getPosASL _box;
            {
                _x params ["_how", "_end"];
                private _spike = [6] call autotest_racks_fnc_spike;
                [format ["%1, %2: connected", _title, _how], [_box, _spike] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
                if (_radio isNotEqualTo "") then { [_title + ": the radio has the antenna", [_radio, "ACRE_243CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna] call autotest_fnc_check };
                [_box, _spike] call _end;
                // a deleted one may come back with another mast: the rack waits 3 s for it
                [format ["%1, %2: over within 6 s, cable gone", _title, _how], [_box, _spike, 6] call autotest_racks_fnc_waitFree] call autotest_fnc_check;
                if (_radio isNotEqualTo "") then { [format ["%1, %2: the radio has its own antenna", _title, _how], [_radio, "ACRE_100CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna, [_radio] call autotest_racks_fnc_antennas] call autotest_fnc_check };
                _box setPosASL _place;
                deleteVehicle _spike;
                uiSleep 0.1;
            } forEach [
                ["antenna destroyed", { (_this select 1) setDamage [1, false] }],
                ["antenna deleted", { deleteVehicle (_this select 1) }],
                ["antenna moved 20 m", { (_this select 1) setPosASL (getPosASL (_this select 1) vectorAdd [20, 0, 0]) }],
                ["rack moved 20 m", { (_this select 0) setPosASL (getPosASL (_this select 0) vectorAdd [0, 20, 0]) }]
            ];
            [_box] call autotest_racks_fnc_clean;
        } forEach ["", "ACRE_PRC152"];
    }, 120],

    ["Mast on and off: the rack goes on with the new ground spike, the one next to it stays out of it", {
        private _box = [[["slots", 1]]] call autotest_racks_fnc_box;
        private _spike = [6] call autotest_racks_fnc_spike;
        private _neighbour = [6, 1.5] call autotest_racks_fnc_spike;
        private _place = getPosASL _spike;
        ["empty rack: connected", [_box, _spike] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        // the server looks once a second what stands around
        uiSleep 1.5;
        private _fnc_change = {
            params ["_title", "_mast", "_class", "_radio"];
            private _old = [_box] call acrex_racks_fnc_getExternalAntenna;
            // unscheduled, as the ACE action
            isNil { [player, _old, _mast] call acre_sys_gsa_fnc_handleMast };
            private _there = [{ typeOf ([_this select 0] call acrex_racks_fnc_getExternalAntenna) == (_this select 1) }, 5, [_box, _class]] call autotest_fnc_waitFor;
            private _new = [_box] call acrex_racks_fnc_getExternalAntenna;
            [_title + ": connected to the new one within 5 s", _there && { ([_box, _new] call autotest_racks_fnc_connection) isEqualTo [true, true, true] }, [typeOf _new, [_box, _new] call autotest_racks_fnc_connection]] call autotest_fnc_check;
            [_title + ": in the same place", getPosASL _new vectorDistance _place < 0.5, [getPosASL _new, _place]] call autotest_fnc_check;
            if (_radio isNotEqualTo "") then {
                private _component = getText (configFile >> "acrex_racks_antennas" >> _class >> "component");
                [_title + ": the radio has its antenna", [_radio, _component] call autotest_racks_fnc_waitAntenna, [_radio] call autotest_racks_fnc_antennas] call autotest_fnc_check;
            };
            uiSleep 1.5;
            [_title + ": the one next to it is as before, no third one", [alive _neighbour, [_neighbour] call acrex_racks_fnc_hasRacks, count (nearestObjects [ORIGIN, ["vhf30108spike", "vhf30108Item"], 60])], [true, false, 2]] call autotest_fnc_checkEqual;
        };
        ["empty rack, mast on", true, "vhf30108Item", ""] call _fnc_change;
        ["empty rack, mast off", false, "vhf30108spike", ""] call _fnc_change;

        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
        ["radio mounted", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        [_radio, "ACRE_243CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna;
        // ACRE2 looks once a second where its radios are
        uiSleep 2;
        ["with a radio, mast on", true, "vhf30108Item", _radio] call _fnc_change;
        ["with a radio, mast off", false, "vhf30108spike", _radio] call _fnc_change;

        private _last = [_box] call acrex_racks_fnc_getExternalAntenna;
        isNil { [player, _last] call acre_sys_gsa_fnc_pickUp };
        ["picked up: over within 6 s", [_box, _last, 6] call autotest_racks_fnc_waitFree] call autotest_fnc_check;
        ["the radio has its own antenna", [_radio, "ACRE_100CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna, [_radio] call autotest_racks_fnc_antennas] call autotest_fnc_check;
        ["the one next to it isn't taken instead", [_neighbour] call acrex_racks_fnc_hasRacks, false] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["A player's own radio and the antenna of a rack", {
        private _box = [[["slots", 1]]] call autotest_racks_fnc_box;
        private _spike = [6] call autotest_racks_fnc_spike;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        // ACRE2's cable between a ground spike and a player
        private _fnc_acreCable = { (missionNamespace getVariable ["acre_sys_core_connectorRopeHelpers", []]) findIf { !isNull _x } != -1 };
        ["connected, empty", [_box, _spike] call acrex_racks_fnc_connectServer] call autotest_fnc_check;

        // as from a menu that was already open
        ["acre_sys_gsa_connectGsa", [_spike, _radio, player]] call CBA_fnc_serverEvent;
        uiSleep 2;
        ["the player's radio has its own antenna again", [[_radio] call autotest_racks_fnc_antennas, [_radio] call acrex_racks_fnc_getRadioAntenna], [["ACRE_100CM_VHF_TNC"], objNull]] call autotest_fnc_checkEqual;
        ["no cable of ACRE2, no mark", [call _fnc_acreCable, _spike getVariable ["acre_sys_gsa_connectedRadio", ""]], [false, ""]] call autotest_fnc_checkEqual;
        ["the rack is still connected", [_box, _spike] call autotest_racks_fnc_connection, [true, true, true]] call autotest_fnc_checkEqual;

        // ACRE2's action "disconnect" at the ground spike, while a radio is in the rack
        [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
        ["mounted", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["it has the antenna", [_radio, "ACRE_243CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna] call autotest_fnc_check;
        uiSleep 2;
        [player, _spike] call acre_sys_gsa_fnc_disconnect;
        ["disconnected at the ground spike: over within 5 s", [_box, _spike, 5] call autotest_racks_fnc_waitFree] call autotest_fnc_check;
        ["the radio has its own antenna", [_radio, "ACRE_100CM_VHF_TNC"] call autotest_racks_fnc_waitAntenna, [_radio] call autotest_racks_fnc_antennas] call autotest_fnc_check;
        [player, _box, 0, _radio] call acrex_racks_fnc_takeRadioServer;
        [_box, 0, EMPTY, 5] call autotest_racks_fnc_waitState;

        // connected by the player first, then mounted: the rack takes the connection over
        ["acre_sys_gsa_connectGsa", [_spike, _radio, player]] call CBA_fnc_serverEvent;
        uiSleep 1;
        ["the player's radio is connected", [_radio] call acrex_racks_fnc_getRadioAntenna, _spike] call autotest_fnc_checkEqual;
        [player, _box, 0, _radio] call acrex_racks_fnc_mountRadioServer;
        ["mounted again", [_box, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        uiSleep 1.5;
        ["the rack has the connection, ACRE2's cable is gone", [[_box, _spike] call autotest_racks_fnc_connection, call _fnc_acreCable], [[true, true, true], false]] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 90],

    ["ACRE2 racks on other objects keep their extra power", {
        player setPosASL AGLToASL ORIGIN;
        private _box = createVehicle ["Box_NATO_Equip_F", ORIGIN vectorAdd [2, 0, 0], [], 0, "CAN_COLLIDE"];
        [_box, {}] call acrex_racks_fnc_initRacks;
        [{ [_this] call acre_api_fnc_areVehicleRacksInitialized }, 20, _box] call autotest_fnc_waitFor;
        [_box, ["ACRE_VRC110", "Plain", "PLN", true, ["external"], [], "", [], []], false, { true }] call acre_api_fnc_addRackToVehicle;
        ["rack within 10 s", [{ ([_this] call acre_sys_rack_fnc_getVehicleRacks) isNotEqualTo [] }, 10, _box] call autotest_fnc_waitFor] call autotest_fnc_check;
        private _rack = ([_box] call acre_sys_rack_fnc_getVehicleRacks) param [0, ""];
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        uiSleep 1;
        [_rack, _radio, player] call acre_sys_rack_fnc_mountRadio;
        uiSleep 1;
        ["PRC-152 sends with 20 W there", [_radio] call autotest_racks_fnc_power, ["VAA", 20000]] call autotest_fnc_checkEqual;
        ["the box is no Radio Station Rack", [_box] call acrex_racks_fnc_isRack, false] call autotest_fnc_checkEqual;
        [_rack, player] call acre_sys_rack_fnc_unmountRadio;
        uiSleep 1;
        [_box] call autotest_racks_fnc_clean;
    }, 60]
]
