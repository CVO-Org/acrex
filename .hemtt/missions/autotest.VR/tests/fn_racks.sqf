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
 * A box as a Radio Station Rack next to the player. 0: settings
 */
autotest_racks_fnc_box = {
    params ["_settings"];
    player setPosASL AGLToASL ORIGIN;
    private _box = createVehicle ["Box_NATO_Equip_F", ORIGIN vectorAdd [2, 0, 0], [], 0, "CAN_COLLIDE"];
    _box allowDamage false;
    [_box, _settings] call acrex_racks_fnc_initRack;
    _box
};

/*
 * A new radio for the player. 0: class. Returns its ID in lower case
 */
autotest_racks_fnc_newRadio = {
    params ["_class"];
    private _fnc_list = { ([] call acre_api_fnc_getCurrentRadioList) apply { toLower _x } };
    private _before = call _fnc_list;
    player addItemToBackpack _class;
    private _start = toLower _class + "_id_";
    private _until = diag_tickTime + 30;
    private _new = [];
    waitUntil { uiSleep 0.2; _new = ((call _fnc_list) - _before) select { _x find _start == 0 }; _new isNotEqualTo [] || { diag_tickTime > _until } };
    _new param [0, ""]
};

/*
 * 0: object, 1: slot, 2: state, 3: seconds (default: 20). Whether the slot gets there in time
 */
autotest_racks_fnc_waitState = {
    params ["_object", "_slot", "_state", ["_time", 20]];
    [{
        params ["_object", "_slot", "_state"];
        (((_object getVariable ["acrex_racks_slots", []]) param [_slot, []]) param [2, -1]) == _state
    }, _time, [_object, _slot, _state]] call autotest_fnc_waitFor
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

autotest_racks_fnc_clean = {
    params ["_object"];
    deleteVehicle _object;
    { player removeItem _x } forEach (items player select { (_x select [0, 5]) == "ACRE_" });
    { deleteVehicle _x } forEach (nearestObjects [ORIGIN, ["GroundWeaponHolder", "WeaponHolderSimulated"], 30]);
    uiSleep 1;
};

[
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
            if (_radio isEqualTo "") then { [_class + ": the player has one", false] call autotest_fnc_check; continue };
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
        ["a ground spike is for the radios with its plug", _radios select { getNumber (configFile >> "acrex_racks_radios" >> ([_x] call acrex_racks_fnc_getRadioClass) >> "groundSpike") == 1 }, _radios select [0, 3]] call autotest_fnc_checkEqual;
        ["the first of them would be connected", [_box] call acrex_racks_fnc_getConnectRadio, _radios select 0] call autotest_fnc_checkEqual;
        private _menu = [_box, player] call acrex_racks_fnc_rackActions;
        ["menu: one entry per slot", count _menu, 5] call autotest_fnc_checkEqual;
        [_box] call autotest_racks_fnc_clean;
    }, 150],

    ["The menu mounts and takes out, ACRE2's own action is not needed", {
        private _box = [[["slots", 1]]] call autotest_racks_fnc_box;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        private _fnc_menu = { private _list = []; isNil { _list = [_box, player] call acrex_racks_fnc_rackActions }; _list };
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
        private _fnc_access = { private _ok = false; isNil { _ok = ([_rack, "getState", "allowed"] call acre_sys_data_fnc_dataEvent) isEqualTo ["external"] }; _ok };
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
