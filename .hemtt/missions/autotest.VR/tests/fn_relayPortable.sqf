/*
* Author: Zorn
* Suite: the portable relay case (addon relay_portable).
* Sets a case up like the self action does (deployServer), mounts a PRC-152 as the menu does, connects
* the case to a ground spike with mast and checks that the relay then uses the ground spike's antenna. Then the ways
* the connection ends (disconnect, ground spike too far, radio taken out, case destroyed) and packing up.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["relayPortable"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

#define ORIGIN [4600, 2600, 0]
#define COLOURS ["sand", "olive", "black", "gray"]
// cases for one kind of radio: [class part, radio class, mount of the model]
#define FIXED [["prc117f_olive", "ACRE_PRC117F", "prc117f"], ["prc152_olive", "ACRE_PRC152", "prc152"], ["prc148_olive", "ACRE_PRC148", "prc148"]]
// the 3DEN attributes of a case
#define PROPERTIES ["acrex_relay_portable_radio", "acrex_relay_portable_channel", "acrex_relay_portable_connectAtStart", "acrex_relay_portable_name", "acrex_relay_portable_mode", "acrex_relay_mode", "acrex_relay_preset"]

// globals: the tests run later, from autotest_fnc_runAll, where this file's local variables are gone
autotest_relayPortable_fnc_relay = {
    params ["_case"];
    (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _case } param [0, createHashMap]
};

/*
 * Whether a new case is a Radio Station Rack that ACRE2 has prepared, within 60 s. Then in Relay Mode, unless 1: false
 */
autotest_relayPortable_fnc_ready = {
    params ["_case", ["_relay", true]];
    [{ [_this] call acrex_racks_fnc_isRack }, 10, _case] call autotest_fnc_waitFor;
    if (_relay) then { [_case, 0, "relay"] call acrex_racks_fnc_setMode };
    private _ready = [{ [_this] call acrex_racks_fnc_isRack && { [_this] call acre_api_fnc_areVehicleRacksInitialized } }, 60, _case] call autotest_fnc_waitFor;
    if (!_ready) then { autotest_endSuite = "a case didn't get ready within 60 s" };
    _ready
};

/*
 * The player mounts a radio in a case, or takes it out: as the menu does, then waits until it is there (15 s)
 */
autotest_relayPortable_fnc_mount = {
    params ["_case", "_radio"];
    // in reach, the server checks that
    if (player distance _case > 8) then { player setPosASL (getPosASL _case vectorAdd [-2, 0, 0]) };
    [player, _case, 0, _radio] call acrex_racks_fnc_mountRadio;
    private _in = [{ ([_this select 0] call acrex_racks_fnc_getRadios) isEqualTo [toLower (_this select 1)] }, 15, [_case, _radio]] call autotest_fnc_waitFor;
    if (!_in) then { autotest_endSuite = format ["radio '%1' didn't get into its case within 15 s", _radio] };
    _in
};
autotest_relayPortable_fnc_take = {
    params ["_case", "_radio"];
    // in reach, the server checks that
    if (player distance _case > 8) then { player setPosASL (getPosASL _case vectorAdd [-2, 0, 0]) };
    [player, _case, 0, _radio] call acrex_racks_fnc_takeRadio;
    // free again (state 0) only once its ACRE2 rack is gone, half a second after the radio: until then no other one goes in
    private _out = [{ (((_this select 0) getVariable ["acrex_racks_slots", [["", "", 0]]]) select 0 select 2) == 0 && { toLower (_this select 1) in ((items player) apply { toLower _x }) } }, 15, [_case, _radio]] call autotest_fnc_waitFor;
    if (!_out) then { autotest_endSuite = format ["radio '%1' didn't come back out of its case within 15 s", _radio] };
    _out
};

/*
 * Where the cable ends at a case (ASL): its antenna socket, a memory point of the model
 */
autotest_relayPortable_fnc_socket = {
    params ["_case"];
    _case modelToWorldWorld (_case selectionPosition ["antenna", "Memory"])
};

/*
 * Whether a point (ASL) is at the case's antenna socket
 */
/*
 * Whether a case is connected to this ground spike and its radio has the antenna. At start the case is connected at once, its radio
 * comes later
 */
autotest_relayPortable_fnc_hasAntenna = {
    params ["_case", "_gsa"];
    private _radio = ([_case] call acrex_racks_fnc_getRadios) param [0, ""];
    ([_case] call acrex_racks_fnc_getExternalAntenna) isEqualTo _gsa && { _radio isNotEqualTo "" } && { ([_radio] call acrex_racks_fnc_getRadioAntenna) isEqualTo _gsa }
};

/*
 * Waits until the relay of a case uses this antenna (ACRE2 component), at most 5 s: what the rack says is kept for up to 1 s
 */
autotest_relayPortable_fnc_usesAntenna = {
    params ["_case", "_component"];
    [{ (([[_this select 0] call autotest_relayPortable_fnc_relay] call acrex_relay_fnc_getRelayAntenna) select 2) == (_this select 1) }, 5, [_case, _component]] call autotest_fnc_waitFor
};

/*
 * Whether there is no relay of a portable case any more
 */
autotest_relayPortable_fnc_noCases = { ((call acrex_relay_fnc_getRelays) findIf { (_x get "object") isKindOf "acrex_relay_portable_base" }) == -1 };

autotest_relayPortable_fnc_atSocket = {
    params ["_point", "_case"];
    _point vectorDistance ([_case] call autotest_relayPortable_fnc_socket) < 0.15
};

/*
 * The entries of the case's menu "Racks" for the player: radios to mount, or the mounted radio
 */
autotest_relayPortable_fnc_menu = {
    params ["_case"];
    private _entries = [];
    // unscheduled, as ACE calls it
    isNil { _entries = ([_case, player] call acrex_racks_fnc_rackActions) apply { (_x select 0) select 0 } };
    _entries
};

/*
 * The mounts a case shows in its slot
 */
autotest_relayPortable_fnc_mounts = {
    params ["_case"];
    ["empty", "prc77", "prc117f", "sem70", "prc152", "prc148"] select { _case animationSourcePhase ("mount_1_" + _x) == 0 }
};

/*
 * One entry of a list of ACE actions made by a function (ace_interact_menu_fnc_createAction), as a player would choose it.
 * 0: the list, 1: name of the action, 2: object, 3: true: its children instead of its statement
 * Returns the children, or whether the entry was there
 */
autotest_relayPortable_fnc_choose = {
    params ["_list", "_name", "_object", ["_children", false]];
    private _index = _list findIf { ((_x select 0) select 0) == _name };
    if (_index == -1) exitWith { [false, []] select _children };
    ((_list select _index) select 0) params ["", "", "", "_statement", "_condition", "_insert", "_args"];
    if !([_object, player, _args] call _condition) exitWith { [false, []] select _children };
    private _found = [];
    if (_children) exitWith { isNil { _found = [_object, player, _args] call _insert }; _found };
    isNil { [_object, player, _args] call _statement };
    true
};

/*
 * An ACE action from the config of an object or of the player.
 * 0: config of the action, 1: object, 2: "condition", "statement" or "insertChildren"
 */
autotest_relayPortable_fnc_action = {
    params ["_cfg", "_target", "_entry"];
    private _player = player;
    private _result = true;
    isNil {
        // a statement returns nothing
        if (_entry isEqualTo "statement") then { call compile getText (_cfg >> _entry) } else { _result = call compile getText (_cfg >> _entry) };
    };
    _result
};

/*
 * Whether a soldier in this uniform and vest, both empty, can carry all items with this backpack, each item in the uniform,
 * the vest or the backpack: every way to spread them is tried
 */
autotest_relayPortable_fnc_fits = {
    params ["_unit", "_backpack", "_items"];
    removeBackpackGlobal _unit;
    _unit addBackpackGlobal _backpack;
    private _ways = 3 ^ count _items;
    private _found = false;
    for "_way" from 0 to (_ways - 1) do {
        { clearItemCargoGlobal _x; clearWeaponCargoGlobal _x; clearMagazineCargoGlobal _x } forEach [uniformContainer _unit, vestContainer _unit, unitBackpack _unit];
        private _rest = _way;
        private _all = true;
        {
            private _place = _rest mod 3;
            _rest = floor (_rest / 3);
            private _ok = switch (_place) do {
                case 0: { _unit canAddItemToBackpack _x };
                case 1: { _unit canAddItemToVest _x };
                default { _unit canAddItemToUniform _x };
            };
            if (!_ok) exitWith { _all = false };
            switch (_place) do {
                case 0: { (unitBackpack _unit) addItemCargoGlobal [_x, 1] };
                case 1: { (vestContainer _unit) addItemCargoGlobal [_x, 1] };
                default { (uniformContainer _unit) addItemCargoGlobal [_x, 1] };
            };
        } forEach _items;
        if (_all) exitWith { _found = true };
    };
    _found
};

/*
 * The PRC-152 that the tests hand on, which the player has to carry at the start of a test. When an earlier test has lost it, the
 * suite ends here
 */
autotest_relayPortable_fnc_radio = {
    params ["_ctx"];
    private _radio = _ctx getOrDefault ["radio", ""];
    if (_radio isNotEqualTo "" && { toLower _radio in (([] call acre_api_fnc_getCurrentRadioList) apply { toLower _x }) }) exitWith { _radio };
    autotest_endSuite = format ["an earlier test has lost the radio '%1' that the next ones need", _radio];
    ""
};

/*
 * Gives the player a new radio and returns its ID
 */
autotest_relayPortable_fnc_newRadio = {
    params ["_class"];
    private _before = [] call acre_api_fnc_getCurrentRadioList;
    player addItemToBackpack _class;
    private _fnc_new = { (([] call acre_api_fnc_getCurrentRadioList) - _before) select { ([_x] call acre_api_fnc_getBaseRadio) == _class } };
    private _until = diag_tickTime + 30;
    waitUntil { uiSleep 0.2; (call _fnc_new) isNotEqualTo [] || { diag_tickTime > _until } };
    if ((call _fnc_new) isEqualTo []) then { autotest_endSuite = format ["the player got no %1 with an ID within 30 s, backpack '%2'", _class, backpack player] };
    (call _fnc_new) param [0, ""]
};

/*
 * How loose a rope hangs, from its segments (the ends alone do not show it).
 * 0: rope, 1: start, 2: end (both ASL)
 * Returns [its way minus the straight way between the ends, how far it hangs below the straight line at most] in metres
 */
autotest_relayPortable_fnc_slack = {
    params ["_rope", "_from", "_to"];
    private _points = [_from] + ((ropeSegments _rope) apply { getPosWorld _x }) + [_to];
    private _way = 0;
    private _sag = 0;
    private _flat = (_from vectorDistance [_to select 0, _to select 1, _from select 2]) max 0.01;
    for "_i" from 1 to (count _points - 1) do {
        private _point = _points select _i;
        _way = _way + (_point vectorDistance (_points select (_i - 1)));
        private _part = ((_from vectorDistance [_point select 0, _point select 1, _from select 2]) / _flat) min 1;
        _sag = _sag max ((_from select 2) + _part * ((_to select 2) - (_from select 2)) - (_point select 2));
    };
    [_way - (_from vectorDistance _to), _sag]
};

/*
 * The mast of a case's ground spike comes off and on again, twice: it has to stay in place and connected, with one cable.
 * The first ground spike is tilted, like one a script creates on a slope: the new ones stand upright in the same place.
 * 0: the suite's context, 1: distance of the place from ORIGIN, 2: ACRE2's entry for the radio's object is gone, as
 * right after the case it was in before has been deleted (ACRE2 then cannot disconnect the old ground spike)
 */
autotest_relayPortable_fnc_mast = {
    params ["_ctx", "_y", "_objectGone"];
    private _pos = AGLToASL (ORIGIN vectorAdd [0, _y, 0]);
    player setPosASL _pos;
    // a clean start: nothing of the tests before
    private _cables = { count allMissionObjects "acre_sys_core_connectorHelper" };
    ["no cable left of earlier tests", call _cables, 0] call autotest_fnc_checkEqual;

    private _case = [player, "acrex_relay_portable_deployed_olive", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
    private _gsa = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
    _gsa setVectorDirAndUp [vectorNormalized [0.5, 0.8, -0.2], vectorNormalized [0.05, 0.25, 1]];
    private _ready = [_case] call autotest_relayPortable_fnc_ready;
    ["case ready within 60 s", _ready] call autotest_fnc_check;
    private _radio = [_ctx] call autotest_relayPortable_fnc_radio;
    if (_radio isEqualTo "") exitWith {};
    [_case, _radio] call autotest_relayPortable_fnc_mount;
    // ACRE2 looks the radios up once a second
    private _known = [{ ([_this select 0] call acre_sys_radio_fnc_getRadioObject) in [player, _this select 1] }, 15, [_radio, _case]] call autotest_fnc_waitFor;
    ["ACRE2 knows the radio's object", _known, str ([_radio] call acre_sys_radio_fnc_getRadioObject)] call autotest_fnc_check;
    ["connected", [_case, _gsa] call acrex_racks_fnc_connectServer] call autotest_fnc_check;

    private _place = getPosASL _gsa;
    private _dir = getDir _gsa;
    private _table = acre_sys_server_objectIdRelationTable;
    private _entry = _table getVariable _radio;
    // ground spikes around the case, cable ends and ACRE2's cable variables, for the log
    private _fnc_state = {
        params ["_case"];
        [
            (nearestObjects [_case, ["vhf30108Item", "vhf30108spike"], 50]) apply { [typeOf _x, getPosASL _x, getPosWorld _x, vectorUp _x, getDir _x, _x distance _case, local _x, alive _x, damage _x, _x getVariable ["acre_sys_gsa_connectedRadio", ""]] },
            (allMissionObjects "acre_sys_core_connectorHelper") apply { [getPosASL _x, _x distance _case, owner _x, typeOf attachedTo _x] },
            acre_sys_core_connectorRope,
            acre_sys_core_connectorRopeHelpers
        ]
    };
    {
        _x params ["_title", "_mast", "_class"];
        private _before = [_case] call _fnc_state;
        // unscheduled, like the ACE action
        isNil {
            if (_objectGone) then { _table setVariable [_radio, [objNull, objNull]] };
            [player, _gsa, _mast] call acre_sys_gsa_fnc_handleMast;
        };
        // longer than both checks of the connection (ours and ACRE2's, 1 s each)
        uiSleep 3;
        _gsa = (nearestObjects [_case, [_class], 50]) param [0, objNull];
        private _log = [_before, [_case] call _fnc_state];
        [_title + ": connected to the new object", !isNull _gsa && { ([_case] call acrex_racks_fnc_getExternalAntenna) isEqualTo _gsa }, _log] call autotest_fnc_check;
        [_title + ": within 0.5 m of the old place", getPosASL _gsa vectorDistance _place < 0.5, [_place, getPosASL _gsa]] call autotest_fnc_check;
        [_title + ": upright, same direction", vectorUp _gsa vectorDistance [0, 0, 1] < 0.01 && { abs (getDir _gsa - _dir) < 1 }, [vectorUp _gsa, getDir _gsa, _dir]] call autotest_fnc_check;
        [_title + ": only the case's cable", call _cables, 2] call autotest_fnc_checkEqual;
    } forEach [
        ["mast off", false, "vhf30108spike"], ["mast on", true, "vhf30108Item"],
        ["mast off again", false, "vhf30108spike"], ["mast on again", true, "vhf30108Item"]
    ];
    _table setVariable [_radio, _entry];

    // another ground spike that a player connects right after: no mast change, it stays where it is
    private _other = createVehicle ["vhf30108spike", ASLToATL (_pos vectorAdd [2, 4, 0]), [], 0, "CAN_COLLIDE"];
    private _otherPos = getPosASL _other;
    ["acre_sys_gsa_disconnectGsa", [_gsa, player, _radio]] call CBA_fnc_serverEvent;
    // still there after a second: no mast change, the connection is over
    uiSleep 3;
    ["acre_sys_gsa_connectGsa", [_other, _radio, player]] call CBA_fnc_serverEvent;
    uiSleep 3;
    ["another ground spike: connected, not moved", [
        [_case] call acrex_racks_fnc_getExternalAntenna, getPosASL _other vectorDistance _otherPos < 0.01, getPosASL _gsa vectorDistance _place < 0.5
    ], [_other, true, true]] call autotest_fnc_checkEqual;

    // disconnected at the case: a mast change does not connect it again
    [_case] call acrex_racks_fnc_disconnectServer;
    isNil { [player, _other, true] call acre_sys_gsa_fnc_handleMast };
    uiSleep 2;
    ["disconnected by hand: stays disconnected after a mast change", [
        [_case] call acrex_racks_fnc_getExternalAntenna, [_radio] call acrex_racks_fnc_getRadioAntenna, call _cables
    ], [objNull, objNull, 0]] call autotest_fnc_checkEqual;

    [_case, _radio] call autotest_relayPortable_fnc_take;
    ["radio back with the player", [{ _this in ([] call acre_api_fnc_getCurrentRadioList) }, 10, _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
    { deleteVehicle _x } forEach ([_case] + nearestObjects [_case, ["vhf30108Item", "vhf30108spike"], 50]);
    while { "ACRE_VHF30108MAST" in items player } do { player removeItem "ACRE_VHF30108MAST" };
    player setPosASL AGLToASL ORIGIN;
};

[
    ["Config: case items and deployed cases", {
        params ["_ctx"];
        private _fixed = FIXED apply { _x select 0 };
        {
            private _item = "acrex_relay_portable_case_" + _x;
            private _deployed = "acrex_relay_portable_deployed_" + _x;
            private _itemCfg = configFile >> "CfgWeapons" >> _item;
            private _cfg = configFile >> "CfgVehicles" >> _deployed;
            // those for one kind of radio are hidden: in no list, only by their class name
            private _scope = [2, 1] select (_x in _fixed);
            [_item + " exists, scope", [isClass _itemCfg, getNumber (_itemCfg >> "scope"), getNumber (_itemCfg >> "scopeArsenal")], [true, _scope, _scope]] call autotest_fnc_checkEqual;
            [_item + " mass 180 (Kitbag yes, Assault Pack no)", getNumber (_itemCfg >> "ItemInfo" >> "mass"), 180] call autotest_fnc_checkEqual;
            [_item + " -> " + _deployed, getText (_itemCfg >> "acrex_relay_portable_deployed"), _deployed] call autotest_fnc_checkEqual;
            [_deployed + " -> " + _item, getText (_cfg >> "acrex_relay_portable_item"), _item] call autotest_fnc_checkEqual;
            [_deployed + " scope / scopeCurator", [getNumber (_cfg >> "scope"), getNumber (_cfg >> "scopeCurator")], [_scope, _scope]] call autotest_fnc_checkEqual;
            [_deployed + " no inventory", getNumber (_cfg >> "maximumLoad"), 0] call autotest_fnc_checkEqual;
            [_deployed + " case actions",
                ["acrex_relay_checks", "acrex_relay_portable_connect", "acrex_relay_portable_disconnect",
                 "acrex_relay_portable_pack", "acrex_relay_portable_openLid", "acrex_relay_portable_closeLid", "acre_sys_rack_racks"]
                select { !isClass (_cfg >> "ACE_Actions" >> "ACE_MainActions" >> _x) }, []] call autotest_fnc_checkEqual;
            [_deployed + ": ACRE2 doesn't add its own action Racks", _deployed in (missionNamespace getVariable ["acre_sys_rack_initializedVehicleClasses", []])] call autotest_fnc_check;
            [_item + ": inventory picture", fileExists getText (_itemCfg >> "picture"), getText (_itemCfg >> "picture")] call autotest_fnc_check;
            [_deployed + ": preview picture", fileExists getText (_cfg >> "editorPreview"), getText (_cfg >> "editorPreview")] call autotest_fnc_check;
            [_deployed + ": 3DEN attributes", PROPERTIES - (("true" configClasses (_cfg >> "Attributes")) apply { getText (_x >> "property") }), []] call autotest_fnc_checkEqual;
        } forEach (COLOURS + (FIXED apply { _x select 0 }));
        {
            _x params ["_name", "_radio"];
            private _cfg = configFile >> "CfgVehicles" >> ("acrex_relay_portable_deployed_" + _name);
            [_name + ": takes only its radio", getArray (_cfg >> "acrex_racks_allowedRadios"), [_radio]] call autotest_fnc_checkEqual;
        } forEach FIXED;
        ["self action Deploy", isClass (configFile >> "CfgVehicles" >> "CAManBase" >> "ACE_SelfActions" >> "ACE_Equipment" >> "acrex_relay_portable_deploy")] call autotest_fnc_check;
        // hemtt adds the hidden ones when it builds: their scope keeps them out of the lists
        ["deployed cases in CfgPatches units[] (Zeus)", (COLOURS apply { "acrex_relay_portable_deployed_" + _x }) - getArray (configFile >> "CfgPatches" >> "acrex_relay_portable" >> "units"), []] call autotest_fnc_checkEqual;
    }],

    ["Deploy: only with a case, on foot, on land", {
        params ["_ctx"];
        player setPosASL AGLToASL ORIGIN;
        while { "acrex_relay_portable_case_sand" in items player } do { player removeItem "acrex_relay_portable_case_sand" };
        ["no case: cannot deploy", [player] call acrex_relay_portable_fnc_canDeploy, false] call autotest_fnc_checkEqual;
        // the same backpack, whatever suite ran before or none
        removeBackpackGlobal player;
        player addBackpackGlobal "B_Kitbag_rgr";
        clearAllItemsFromBackpack player;
        player addItemToBackpack "acrex_relay_portable_case_sand";
        ["case in the backpack", "acrex_relay_portable_case_sand" in items player] call autotest_fnc_check;
        ["with a case: can deploy", [player] call acrex_relay_portable_fnc_canDeploy] call autotest_fnc_check;
        private _children = [player] call acrex_relay_portable_fnc_deploy;
        ["one deploy child per carried case type", count _children, 1] call autotest_fnc_checkEqual;
    }],

    ["Deployed case becomes a ground spike relay with one empty slot", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [3, 0, 0]);
        private _case = [player, "acrex_relay_portable_deployed_sand", _pos, 90] call acrex_relay_portable_fnc_deployServer;
        _ctx set ["case", _case];
        ["case created", !isNull _case] call autotest_fnc_check;
        ["case is on the ground", abs (((getPosATL _case) select 2)) < 0.3, getPosATL _case] call autotest_fnc_check;

        private _listed = [{ ((call acrex_relay_fnc_getRelays) findIf { (_x get "object") isEqualTo _this }) != -1 }, 5, _case] call autotest_fnc_waitFor;
        ["in the relay list within 5 s", _listed] call autotest_fnc_check;
        private _relay = [_case] call autotest_relayPortable_fnc_relay;
        ["the relay asks the case for its radio, and needs no ground spike", [_relay getOrDefault ["rackObject", objNull], _relay getOrDefault ["groundSpike", false]], [_case, false]] call autotest_fnc_checkEqual;
        ["starts in Radio Operator Mode, the relay is off", [[_case] call acrex_racks_fnc_getMode, _relay get "active"], ["operator", false]] call autotest_fnc_checkEqual;
        ["case in the server's list of racks", _case in acrex_racks_racks] call autotest_fnc_check;

        ["case ready within 60 s", [_case] call autotest_relayPortable_fnc_ready] call autotest_fnc_check;
        ["one slot, empty, no ACRE2 rack yet", [[_case] call acrex_racks_fnc_getRadios, [_case] call acre_sys_rack_fnc_getVehicleRacks], [[""], []]] call autotest_fnc_checkEqual;
        ["no radio: relay does not work", [_relay, "", ""] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;
        ["findings: no radio, no antenna, not working", [0, 1, 2, 3] apply { [_case, _x] call acrex_relay_fnc_getRelayFindings }, [
            [false, localize "STR_acrex_relay_finding_noRadio"], [false, localize "STR_acrex_relay_finding_radioPowerNone"],
            [false, localize "STR_acrex_relay_finding_noAntenna"], [false, localize "STR_acrex_relay_finding_notWorking"]
        ]] call autotest_fnc_checkEqual;
    }, 90],

    ["Mount a PRC-152: it gets its ACRE2 rack, the case doesn't raise its power", {
        params ["_ctx"];
        private _case = _ctx get "case";
        private _ready = [{ ACRE_DATA_SYNCED && { !isNil "ACRE_SERVER_INIT" } && { ACRE_MAP_LOADED } }, 60] call autotest_fnc_waitFor;
        ["ACRE2 ready", _ready] call autotest_fnc_check;
        // ACRE2's radio list throws script errors while the player has no active radio (sys_data fnc_getPlayerRadioList)
        private _before = if (isNil "ACRE_ACTIVE_RADIO") then { [] } else { [] call acre_api_fnc_getCurrentRadioList };
        // two: the player keeps one when the other goes into the rack
        for "_i" from 1 to 2 do { player addItemToBackpack "ACRE_PRC152" };
        [{ !isNil "ACRE_ACTIVE_RADIO" && { count ((([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" }) >= 2 } }, 30, _before] call autotest_fnc_waitFor;
        private _radio = (([] call acre_api_fnc_getCurrentRadioList) - _before) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" } param [0, ""];
        ["PRC-152 has an ID", _radio isNotEqualTo "", _radio] call autotest_fnc_check;
        _ctx set ["radio", _radio];

        private _fnc_power = { [[_this, "getState", "powerSource"] call acre_sys_data_fnc_dataEvent, ([_this, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "power"] };
        private _power = _radio call _fnc_power;
        private _mounted = [_case, _radio] call autotest_relayPortable_fnc_mount;
        ["radio mounted in the case within 15 s", _mounted, [_case] call acrex_racks_fnc_getRadios] call autotest_fnc_check;
        ["one ACRE2 rack, a VRC-110", ([_case] call acre_sys_rack_fnc_getVehicleRacks) apply { toLower ([_x] call acre_sys_rack_fnc_getRackBaseClassname) }, ["acre_vrc110"]] call autotest_fnc_checkEqual;
        ["the radio's power is the same as before", _radio call _fnc_power, _power] call autotest_fnc_checkEqual;
        private _left = [{ !(_this in ([] call acre_api_fnc_getCurrentRadioList)) }, 5, _radio] call autotest_fnc_waitFor;
        ["radio left the player's inventory within 5 s", _left] call autotest_fnc_check;
        // the relay's radio list is cached for 1 s (acrex_relay_fnc_getRelayRadios)
        private _relayRadio = [{ ([[_this select 0] call autotest_relayPortable_fnc_relay] call acrex_relay_fnc_getRelayRadios) isEqualTo [toLower (_this select 1)] }, 3, [_case, _radio]] call autotest_fnc_waitFor;
        ["relay radio = mounted radio within 3 s", _relayRadio] call autotest_fnc_check;
        ["no ground spike yet: relay works over the radio's own antenna", [[[_case] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable, [_case, "ACRE_100CM_VHF_TNC"] call autotest_relayPortable_fnc_usesAntenna], [true, true]] call autotest_fnc_checkEqual;
        ["no ground spike near: cannot connect", [_case] call acrex_racks_fnc_canConnect, false] call autotest_fnc_checkEqual;
    }, 60],

    ["Connect to a ground spike with mast: the relay uses its antenna", {
        params ["_ctx"];
        private _case = _ctx get "case";
        private _radio = _ctx get "radio";
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (getPosASL _case vectorAdd [4, 0, 0]), [], 0, "CAN_COLLIDE"];
        _ctx set ["gsa", _gsa];
        ["ground spike near: can connect", [_case] call acrex_racks_fnc_canConnect] call autotest_fnc_check;
        ["connectServer", [_case, _gsa] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        ["case's ground spike", [_case] call acrex_racks_fnc_getExternalAntenna, _gsa] call autotest_fnc_checkEqual;
        ["ground spike marked as connected (ACRE2)", _gsa getVariable ["acre_sys_gsa_connectedRadio", ""], _radio] call autotest_fnc_checkEqual;
        private _cable = _case getVariable ["acrex_racks_cable", []];
        ["cable laid", count _cable == 4 && { !isNull (_cable select 0) }, _cable] call autotest_fnc_check;
        ["second connect refused", [_case, _gsa] call acrex_racks_fnc_connectServer, false] call autotest_fnc_checkEqual;

        private _relay = [_case] call autotest_relayPortable_fnc_relay;
        private _works = [{ [_this, "", ""] call acrex_relay_fnc_isRelayUsable }, 5, _relay] call autotest_fnc_waitFor;
        ["relay works within 5 s", _works] call autotest_fnc_check;
        [_case, "ACRE_643CM_VHF_TNC"] call autotest_relayPortable_fnc_usesAntenna;
        ([_relay] call acrex_relay_fnc_getRelayAntenna) params ["_antennaPos", "", "_antenna"];
        ["relay antenna: ground spike with mast", _antenna, "ACRE_643CM_VHF_TNC"] call autotest_fnc_checkEqual;
        private _expected = (getPosASL _gsa) vectorAdd (vectorUp _gsa vectorMultiply 6.43);
        ["relay antenna 6.43 m above the ground spike", (_antennaPos distance _expected) < 0.01, [_antennaPos, _expected]] call autotest_fnc_check;
        ["findings: all fine", [0, 1, 2, 3] apply { ([_case, _x] call acrex_relay_fnc_getRelayFindings) select 0 }, [true, true, true, true]] call autotest_fnc_checkEqual;
        private _state = [_case] call acrex_relay_fnc_getRelayStatus;
        ["getRelayStatus: active, works, antenna, height", ["active", "works", "antenna", "height"] apply { _state get _x }, [true, true, "ACRE_643CM_VHF_TNC", 6.43]] call autotest_fnc_checkEqual;
        ["getRelayStatus: radio and ground spike", [_state get "radio", _state get "groundSpike"],
            [([_case] call acrex_racks_fnc_getRadios) select 0, [_case] call acrex_racks_fnc_getExternalAntenna]] call autotest_fnc_checkEqual;
        ["getRelayStatus: empty for an object that is no relay", count ([player] call acrex_relay_fnc_getRelayStatus), 0] call autotest_fnc_checkEqual;
    }, 30],

    ["Connection ends: disconnect, ground spike too far", {
        params ["_ctx"];
        private _case = _ctx get "case";
        private _gsa = _ctx get "gsa";
        private _relay = [_case] call autotest_relayPortable_fnc_relay;

        [_case] call acrex_racks_fnc_disconnectServer;
        ["disconnect: ground spike free", _gsa getVariable ["acre_sys_gsa_connectedRadio", ""], ""] call autotest_fnc_checkEqual;
        ["disconnect: cable gone", _case getVariable ["acrex_racks_cable", []], []] call autotest_fnc_checkEqual;
        ["disconnect: relay goes on over the radio's own antenna", [[_case, "ACRE_100CM_VHF_TNC"] call autotest_relayPortable_fnc_usesAntenna, [_relay, "", ""] call acrex_relay_fnc_isRelayUsable], [true, true]] call autotest_fnc_checkEqual;

        ["connect again", [_case, _gsa] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        _gsa setPosASL ((getPosASL _case) vectorAdd [20, 0, 0]);
        private _dropped = [{ (_this select 1) getVariable ["acre_sys_gsa_connectedRadio", ""] isEqualTo "" && { ((_this select 0) getVariable ["acrex_racks_cable", []]) isEqualTo [] } }, 6, [_case, _gsa]] call autotest_fnc_waitFor;
        ["20 m away: connection and cable gone within 6 s", _dropped] call autotest_fnc_check;
        ["too far: cannot connect", [_case] call acrex_racks_fnc_canConnect, false] call autotest_fnc_checkEqual;
        _gsa setPosASL ((getPosASL _case) vectorAdd [4, 0, 0]);
    }, 30],

    ["The connection stays when the radio is taken out; packing needs an empty rack and ends it", {
        params ["_ctx"];
        private _case = _ctx get "case";
        private _gsa = _ctx get "gsa";
        private _radio = _ctx get "radio";
        ["connect again", [_case, _gsa] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        ["pack refused with a radio inside", [player, _case] call acrex_relay_portable_fnc_packServer, false] call autotest_fnc_checkEqual;

        [_case, _radio] call autotest_relayPortable_fnc_take;
        private _back = [{ _this in ([] call acre_api_fnc_getCurrentRadioList) }, 10, _radio] call autotest_fnc_waitFor;
        ["radio back with the player", _back] call autotest_fnc_check;
        ["still connected, with its cable, without ACRE2's mark", [[_case] call acrex_racks_fnc_getExternalAntenna, count (_case getVariable ["acrex_racks_cable", []]), _gsa getVariable ["acre_sys_gsa_connectedRadio", ""]], [_gsa, 4, ""]] call autotest_fnc_checkEqual;
        private _state = [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent;
        ["player's radio has its own antenna again", _state param [0, true], false] call autotest_fnc_checkEqual;

        while { "acrex_relay_portable_case_sand" in items player } do { player removeItem "acrex_relay_portable_case_sand" };
        ["pack", [player, _case] call acrex_relay_portable_fnc_packServer] call autotest_fnc_check;
        private _gone = [{ isNull (_this select 0) && { "acrex_relay_portable_case_sand" in items player } }, 5, [_case]] call autotest_fnc_waitFor;
        ["case gone and item back within 5 s", _gone] call autotest_fnc_check;
        ["ground spike free again", [_gsa] call acrex_racks_fnc_isAntennaFree] call autotest_fnc_check;
        ["relay removed", ((call acrex_relay_fnc_getRelays) findIf { isNull (_x get "object") || { (_x get "object") isEqualTo _case } }) == -1] call autotest_fnc_check;
    }, 30],

    ["A destroyed case stops relaying and frees the ground spike", {
        params ["_ctx"];
        private _gsa = _ctx get "gsa";
        private _radio = _ctx get "radio";
        private _case = [player, "acrex_relay_portable_deployed_olive", AGLToASL (ORIGIN vectorAdd [3, 3, 0]), 0] call acrex_relay_portable_fnc_deployServer;
        _ctx set ["case2", _case];
        private _racks = [_case] call autotest_relayPortable_fnc_ready;
        ["case ready within 60 s", _racks] call autotest_fnc_check;
        [_case, _radio] call autotest_relayPortable_fnc_mount;
        [{ ([_this select 0] call acrex_racks_fnc_getRadios) isEqualTo [_this select 1] }, 10, [_case, _radio]] call autotest_fnc_waitFor;
        ["connect", [_case, _gsa] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        private _relay = [_case] call autotest_relayPortable_fnc_relay;
        ["works", [{ [_this, "", ""] call acrex_relay_fnc_isRelayUsable }, 5, _relay] call autotest_fnc_waitFor] call autotest_fnc_check;

        _case setDamage [1, false];
        ["destroyed: relay does not work", [_relay, "", ""] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;
        private _freed = [{ (_this select 1) getVariable ["acre_sys_gsa_connectedRadio", ""] isEqualTo "" && { ((_this select 0) getVariable ["acrex_racks_cable", []]) isEqualTo [] } }, 5, [_case, _gsa]] call autotest_fnc_waitFor;
        ["ground spike freed and cable gone within 5 s", _freed] call autotest_fnc_check;
    }, 120],

    ["Cleanup", {
        params ["_ctx"];
        { deleteVehicle _x } forEach [_ctx getOrDefault ["case", objNull], _ctx getOrDefault ["case2", objNull], _ctx getOrDefault ["gsa", objNull]];
        while { "acrex_relay_portable_case_sand" in items player } do { player removeItem "acrex_relay_portable_case_sand" };
        private _gone = [autotest_relayPortable_fnc_noCases, 5] call autotest_fnc_waitFor;
        ["no case relays left", _gone] call autotest_fnc_check;
    }],

    ["Connect: one entry per free ground spike in reach, nearest first", {
        params ["_ctx"];
        private _radio = (([] call acre_api_fnc_getCurrentRadioList) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" }) param [0, ""];
        ["player still has a PRC-152", _radio isNotEqualTo ""] call autotest_fnc_check;
        _ctx set ["radio", _radio];
        private _case = [player, "acrex_relay_portable_deployed_black", AGLToASL (ORIGIN vectorAdd [0, 20, 0]), 0] call acrex_relay_portable_fnc_deployServer;
        _ctx set ["case3", _case];
        ["case ready within 60 s", [_case] call autotest_relayPortable_fnc_ready] call autotest_fnc_check;
        [_case, _radio] call autotest_relayPortable_fnc_mount;
        ["radio mounted", [{ ([_this select 0] call acrex_racks_fnc_getRadios) isEqualTo [_this select 1] }, 10, [_case, _radio]] call autotest_fnc_waitFor] call autotest_fnc_check;

        private _base = getPosASL _case;
        private _gs   = createVehicle ["vhf30108spike", ASLToATL (_base vectorAdd [3, 0, 0]), [], 0, "CAN_COLLIDE"];
        private _gsm  = createVehicle ["vhf30108Item",  ASLToATL (_base vectorAdd [0, 6, 0]), [], 0, "CAN_COLLIDE"];
        private _far  = createVehicle ["vhf30108Item",  ASLToATL (_base vectorAdd [15, 0, 0]), [], 0, "CAN_COLLIDE"];
        _ctx set ["spikes", [_gs, _gsm, _far]];
        private _children = [_case] call acrex_racks_fnc_connectChildren;
        private _names = _children apply { (_x select 0) select 1 };
        ["two entries (15 m is out of reach)", count _children, 2, _names] call autotest_fnc_checkEqual;
        // names: "<type> (<distance> m)"; the distance is to the model centres
        private _spike = localize "STR_acrex_racks_groundSpike" + " (";
        private _mast = localize "STR_acrex_racks_groundSpikeMast" + " (";
        ["nearest first: spike, then spike with mast", [
            (_names param [0, ""]) select [0, count _spike],
            (_names param [1, ""]) select [0, count _mast]
        ], [_spike, _mast], _names] call autotest_fnc_checkEqual;
        ["connect to the ground spike without mast", [_case, _gs] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        ["connected one gone from the list, the other stays", count ([_case] call acrex_racks_fnc_findAntennas), 1] call autotest_fnc_checkEqual;
        ["antenna: ground spike without mast", [_case, "ACRE_243CM_VHF_TNC"] call autotest_relayPortable_fnc_usesAntenna] call autotest_fnc_check;
    }, 90],

    ["Mast on and off: the case follows ACRE2's new ground spike object", {
        params ["_ctx"];
        private _case = _ctx get "case3";
        private _gs = (_ctx get "spikes") select 0;
        player addItemToBackpack "ACRE_VHF30108MAST";
        // unscheduled, like the ACE action: a test runs scheduled and could be paused in the middle of ACRE2's function
        isNil { [player, _gs, true] call acre_sys_gsa_fnc_handleMast };
        private _fnc_follows = {
            params ["_case", "_class"];
            private _gsa = [_case] call acrex_racks_fnc_getExternalAntenna;
            !isNull _gsa && { typeOf _gsa == _class } && { ((_case getVariable ["acrex_racks_cable", []]) param [3, objNull]) isEqualTo _gsa }
        };
        private _on = [{ _this call (_this select 2) }, 5, [_case, "vhf30108Item", _fnc_follows]] call autotest_fnc_waitFor;
        ["mast on: connected to the new object with mast, cable relaid within 5 s", _on] call autotest_fnc_check;
        ["antenna: with mast", [_case, "ACRE_643CM_VHF_TNC"] call autotest_relayPortable_fnc_usesAntenna] call autotest_fnc_check;
        private _acreHelpers = missionNamespace getVariable ["acre_sys_core_connectorRopeHelpers", []];
        ["no ACRE2 player cable left on the case", _acreHelpers findIf { !isNull _x && { attachedTo _x isEqualTo _case } } == -1, _acreHelpers] call autotest_fnc_check;

        isNil { [player, [_case] call acrex_racks_fnc_getExternalAntenna, false] call acre_sys_gsa_fnc_handleMast };
        private _off = [{ _this call (_this select 2) }, 5, [_case, "vhf30108spike", _fnc_follows]] call autotest_fnc_waitFor;
        ["mast off: connected to the new spike, cable relaid within 5 s", _off] call autotest_fnc_check;
        ["antenna: without mast", [_case, "ACRE_243CM_VHF_TNC"] call autotest_relayPortable_fnc_usesAntenna] call autotest_fnc_check;
    }, 30],

    ["Ground spike picked up: connection and cable end", {
        params ["_ctx"];
        private _case = _ctx get "case3";
        private _radio = _ctx get "radio";
        private _gsa = [_case] call acrex_racks_fnc_getExternalAntenna;
        ["connected before", !isNull _gsa] call autotest_fnc_check;
        isNil { [player, _gsa] call acre_sys_gsa_fnc_pickUp };
        private _ended = [{ isNull ([_this] call acrex_racks_fnc_getExternalAntenna) && { (_this getVariable ["acrex_racks_cable", []]) isEqualTo [] } }, 5, _case] call autotest_fnc_waitFor;
        ["connection and cable gone within 5 s", _ended] call autotest_fnc_check;
        ["ground spike gone", [{ isNull _this }, 3, _gsa] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["relay goes on over the radio's own antenna", [[_case, "ACRE_100CM_VHF_TNC"] call autotest_relayPortable_fnc_usesAntenna, [[_case] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable], [true, true]] call autotest_fnc_checkEqual;

        ["radio back with the player", [_case, _radio] call autotest_relayPortable_fnc_take] call autotest_fnc_check;
        { deleteVehicle _x } forEach ((_ctx get "spikes") + [_case]);
        { player removeItem _x } forEach ["ACRE_VHF30108", "ACRE_VHF30108SPIKE", "ACRE_VHF30108MAST"];
    }, 30],

    ["3DEN: radio at start, connected to the nearest ground spike at start", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 40, 0]);
        private _gsm = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [5, 0, 0]), [], 0, "CAN_COLLIDE"];
        // as the 3DEN attributes do: set in the same frame as the object is created, read by its init one frame later
        private _case = createVehicle ["acrex_relay_portable_deployed_sand", ASLToATL _pos, [], 0, "CAN_COLLIDE"];
        _case setVariable ["acrex_relay_portable_radio", "ACRE_PRC117F", true];
        _case setVariable ["acrex_relay_portable_connectAtStart", true, true];
        _case setVariable ["acrex_relay_portable_mode", "relay", true];
        _ctx set ["case4", _case];
        _ctx set ["gsm4", _gsm];
        private _connected = [{ _this call autotest_relayPortable_fnc_hasAntenna }, 60, [_case, _gsm]] call autotest_fnc_waitFor;
        ["connected to the ground spike, with its radio, within 60 s", _connected, [[_case] call acrex_racks_fnc_getExternalAntenna, [_case] call acrex_racks_fnc_getRadios]] call autotest_fnc_check;
        private _radio = ([_case] call acrex_racks_fnc_getRadios) param [0, ""];
        ["radio at start is a PRC-117F", [_radio] call acre_api_fnc_getBaseRadio, "ACRE_PRC117F"] call autotest_fnc_checkEqual;
        ["in one VRC-103 rack", ([_case] call acre_sys_rack_fnc_getVehicleRacks) apply { [toLower ([_x] call acre_sys_rack_fnc_getRackBaseClassname), [_x] call acre_sys_rack_fnc_getMountedRadio] }, [["acre_vrc103", _radio]]] call autotest_fnc_checkEqual;
        private _works = [{ [[_this] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable }, 5, _case] call autotest_fnc_waitFor;
        ["relay works", _works] call autotest_fnc_check;
        ["closed, as 3DEN places it: no menu", [_case] call autotest_relayPortable_fnc_menu, []] call autotest_fnc_checkEqual;
        { deleteVehicle _x } forEach [_case, _gsm];
        ["relay removed with the case", [autotest_relayPortable_fnc_noCases, 5] call autotest_fnc_waitFor] call autotest_fnc_check;
    }, 90],

    ["Connection stays when the player who mounted the radio walks away", {
        params ["_ctx"];
        private _radio = [_ctx] call autotest_relayPortable_fnc_radio;
        if (_radio isEqualTo "") exitWith {};
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 60, 0]);
        player setPosASL _pos;
        private _case = [player, "acrex_relay_portable_deployed_olive", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
        _ctx set ["case5", _case];
        _ctx set ["gsa5", _gsa];
        ["case ready within 60 s", [_case] call autotest_relayPortable_fnc_ready] call autotest_fnc_check;
        [_case, _radio] call autotest_relayPortable_fnc_mount;
        ["radio mounted", [{ ([_this select 0] call acrex_racks_fnc_getRadios) isEqualTo [_this select 1] }, 10, [_case, _radio]] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["connect", [_case, _gsa] call acrex_racks_fnc_connectServer] call autotest_fnc_check;

        player setPosASL (_pos vectorAdd [0, 50, 0]);
        uiSleep 4;
        ["player 50 m away for 4 s: still connected", [_case] call acrex_racks_fnc_getExternalAntenna, _gsa] call autotest_fnc_checkEqual;
        ["cable still there", ((_case getVariable ["acrex_racks_cable", []]) param [3, objNull]), _gsa] call autotest_fnc_checkEqual;
        ["relay works", [[_case] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable] call autotest_fnc_check;

        player setPosASL _pos;
        [_case, _radio] call autotest_relayPortable_fnc_take;
        ["radio back with the player", [{ _this in ([] call acre_api_fnc_getCurrentRadioList) }, 10, _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
        { deleteVehicle _x } forEach [_case, _gsa];
        player setPosASL AGLToASL ORIGIN;
    }, 120],

    ["A new radio is connected once the server has its first states", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 120, 0]);
        player setPosASL _pos;
        private _case = [player, "acrex_relay_portable_deployed_olive", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
        private _ready = [_case] call autotest_relayPortable_fnc_ready;
        ["case ready within 60 s", _ready] call autotest_fnc_check;
        private _radio = [_ctx] call autotest_relayPortable_fnc_radio;
        if (_radio isEqualTo "") exitWith {};

        ["a radio class without ID is not ready", ["ACRE_PRC152"] call acrex_racks_fnc_isRadioReady, false] call autotest_fnc_checkEqual;
        ["no radio is not ready", [""] call acrex_racks_fnc_isRadioReady, false] call autotest_fnc_checkEqual;
        ["the player's radio is ready", [_radio] call acrex_racks_fnc_isRadioReady] call autotest_fnc_check;

        // as on a dedicated server just after the radio was created: ACRE2's first state has not arrived yet
        [_case, _radio] call autotest_relayPortable_fnc_mount;
        private _data = acre_sys_data_radioData getVariable _radio;
        _data setVariable ["externalAntennaConnected", nil];
        private _own = [_radio] call acrex_racks_fnc_getRadioAntenna;
        ["the case is connected at once, the radio waits", [[_case, _gsa] call acrex_racks_fnc_connectServer, _own], [true, objNull]] call autotest_fnc_checkEqual;
        uiSleep 2;
        ["the radio still waits after 2 s", [_radio] call acrex_racks_fnc_getRadioAntenna, objNull] call autotest_fnc_checkEqual;
        // now it arrives
        _data setVariable ["externalAntennaConnected", [false, objNull]];
        private _fnc_has = { [{ ([_this select 0] call acrex_racks_fnc_getRadioAntenna) isEqualTo (_this select 1) }, _this, [_radio, _gsa]] call autotest_fnc_waitFor };
        ["it has the antenna within 3 s after that", 3 call _fnc_has] call autotest_fnc_check;

        // something resets the radio's connection: it gets the antenna again
        _data setVariable ["externalAntennaConnected", [false, objNull]];
        ["connection of the radio lost: there again within 3 s", 3 call _fnc_has] call autotest_fnc_check;

        // a radio that never gets the state (ACRE2's component cargo): after the wait
        [_case] call acrex_racks_fnc_disconnectServer;
        _data setVariable ["externalAntennaConnected", nil];
        [_case, _gsa] call acrex_racks_fnc_connectServer;
        ["without the first state: within 11 s", 11 call _fnc_has] call autotest_fnc_check;

        [_case] call acrex_racks_fnc_disconnectServer;
        [_case, _radio] call autotest_relayPortable_fnc_take;
        ["radio back with the player", [{ _this in ([] call acre_api_fnc_getCurrentRadioList) }, 10, _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
        { deleteVehicle _x } forEach [_case, _gsa];
        player setPosASL AGLToASL ORIGIN;
    }, 120],

    ["ACRE2 connects a destroyed ground spike: no connection, no cable left", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 140, 0]);
        player setPosASL _pos;
        private _case = [player, "acrex_relay_portable_deployed_olive", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
        private _ready = [_case] call autotest_relayPortable_fnc_ready;
        ["case ready within 60 s", _ready] call autotest_fnc_check;
        private _radio = [_ctx] call autotest_relayPortable_fnc_radio;
        if (_radio isEqualTo "") exitWith {};
        [_case, _radio] call autotest_relayPortable_fnc_mount;
        // cable ends: ours and ACRE2's
        private _before = count allMissionObjects "acre_sys_core_connectorHelper";

        _gsa setDamage [1, false];
        ["ground spike destroyed", alive _gsa, false] call autotest_fnc_checkEqual;
        ["our own connect refuses it", [_case, _gsa] call acrex_racks_fnc_connectServer, false] call autotest_fnc_checkEqual;
        // as sys_gsa fnc_handleMast does after a mast change; ACRE2 does not check whether the ground spike is destroyed
        ["acre_sys_gsa_connectGsa", [_gsa, _radio, player]] call CBA_fnc_serverEvent;
        uiSleep 3;
        ["case, radio and ground spike not connected", [
            [_case] call acrex_racks_fnc_getExternalAntenna,
            ([_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent) select 0,
            _gsa getVariable ["acre_sys_gsa_connectedRadio", ""]
        ], [objNull, false, ""]] call autotest_fnc_checkEqual;
        ["no cable left", count allMissionObjects "acre_sys_core_connectorHelper", _before] call autotest_fnc_checkEqual;

        private _new = createVehicle ["vhf30108spike", ASLToATL (_pos vectorAdd [2, 4, 0]), [], 0, "CAN_COLLIDE"];
        ["a new ground spike can be connected", [_case, _new] call acrex_racks_fnc_connectServer] call autotest_fnc_check;

        // deleted while connected (e.g. by Zeus), and connected again before the case has noticed
        private _next = createVehicle ["vhf30108spike", ASLToATL (_pos vectorAdd [2, -4, 0]), [], 0, "CAN_COLLIDE"];
        deleteVehicle _new;
        waitUntil { isNull _new };
        ["ground spike deleted: another one can be connected at once", [_case, _next] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        deleteVehicle _next;
        // the rack waits 3 s for a new one with another mast, and looks once a second
        private _clean = [{ !(([_this, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent) select 0) }, 8, _radio] call autotest_fnc_waitFor;
        ["that one deleted too: radio not connected within 8 s", _clean] call autotest_fnc_check;
        // deleted objects are gone one frame later
        [{ count allMissionObjects "acre_sys_core_connectorHelper" == _this }, 2, _before] call autotest_fnc_waitFor;
        ["no cable left", count allMissionObjects "acre_sys_core_connectorHelper", _before] call autotest_fnc_checkEqual;

        [_case] call acrex_racks_fnc_disconnectServer;
        [_case, _radio] call autotest_relayPortable_fnc_take;
        ["radio back with the player", [{ _this in ([] call acre_api_fnc_getCurrentRadioList) }, 10, _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
        { deleteVehicle _x } forEach [_case, _gsa];
        player setPosASL AGLToASL ORIGIN;
    }, 120],

    ["Connect without a radio: connected, with a message", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 160, 0]);
        player setPosASL _pos;
        private _case = [player, "acrex_relay_portable_deployed_olive", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
        private _ready = [_case] call autotest_relayPortable_fnc_ready;
        ["case ready within 60 s", _ready] call autotest_fnc_check;
        private _before = count allMissionObjects "acre_sys_core_connectorHelper";

        // messages: the server sends the key, the player's game translates it
        autotest_relayPortable_messages = [];
        private _handler = ["acrex_racks_notify", { autotest_relayPortable_messages pushBack (_this select 0) }] call CBA_fnc_addEventHandler;
        private _shown = "";
        isNil {
            [_case, _gsa, player] call acrex_racks_fnc_connectServer;
            _shown = str (missionNamespace getVariable ["cba_ui_notifyQueue", []]);
        };
        ["acrex_racks_notify", _handler] call CBA_fnc_removeEventHandler;
        private _key = "STR_acrex_racks_connected";
        ["the message is sent as a key", autotest_relayPortable_messages, [_key]] call autotest_fnc_checkEqual;
        ["the player sees the translated text", (localize _key) in _shown && { !(_key in _shown) }, _shown] call autotest_fnc_check;

        ["connected, with a cable, without a mark of ACRE2", [
            alive _case, alive _gsa,
            [_case] call acrex_racks_fnc_getExternalAntenna,
            _gsa getVariable ["acre_sys_gsa_connectedRadio", ""],
            count allMissionObjects "acre_sys_core_connectorHelper"
        ], [true, true, _gsa, "", _before + 2]] call autotest_fnc_checkEqual;
        { deleteVehicle _x } forEach [_case, _gsa];
        player setPosASL AGLToASL ORIGIN;
    }, 100],

    ["Mast off and on again, twice: the ground spike stays in place and connected", {
        params ["_ctx"];
        [_ctx, 180, false] call autotest_relayPortable_fnc_mast;
    }, 120],

    ["The same when ACRE2 no longer knows the radio's object", {
        params ["_ctx"];
        [_ctx, 200, true] call autotest_relayPortable_fnc_mast;
    }, 120],

    ["Cable: starts at the connector of the ground spike, with a mast on top of it", {
        {
            _x params ["_title", "_class", "_distance", "_up", "_height"];
            private _pos = ORIGIN vectorAdd [0, 220 + 20 * _forEachIndex, 0];
            private _gsa = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
            _gsa setVectorDirAndUp [[0, 1, 0], _up];
            // the model of the relay case, without its functions: only the cable counts here
            private _case = createVehicle ["acrex_housings_relay_case", _pos vectorAdd [_distance, 0, 0], [], 0, "CAN_COLLIDE"];
            [_case, _gsa] call acrex_racks_fnc_createCable;
            (_case getVariable ["acrex_racks_cable", []]) params [["_rope", objNull], ["_atGsa", objNull], ["_atCase", objNull]];
            uiSleep 5;

            // the model names only the rod of the ground spike (first visual LOD): the connector sits 7.35 cm above its
            // top and 9.85 cm to its side
            private _box = _gsa selectionPosition ["Spike", 1, "BoundingBox"];
            diag_log text format ["[autotest] cable %1: rod %2, boundingCenter %3, boundingBoxReal %4, connector %5, posASL %6, posWorld %7", _title, _box,
                boundingCenter _gsa, boundingBoxReal _gsa, [_gsa] call acrex_racks_fnc_getConnectorPos, getPosASL _gsa, getPosWorld _gsa];
            _box params [["_min", [0, 0, 0]], ["_max", [0, 0, 0]]];
            [_title + ": the model has the rod", _min isNotEqualTo _max, _box] call autotest_fnc_check;
            private _middle = (_min vectorAdd _max) vectorMultiply 0.5;
            private _expected = _gsa modelToWorldWorld [(_middle select 0) - 0.0985, _middle select 1, (_max select 2) + 0.0735];
            [_title + ": cable starts at the connector", getPosWorld _atGsa vectorDistance _expected < 0.05, [getPosWorld _atGsa, _expected]] call autotest_fnc_check;
            private _caseEnd = [_case] call autotest_relayPortable_fnc_socket;
            private _ends = (ropeEndPosition _rope) apply { AGLToASL _x };
            [_title + ": the rope's ends are at the case's socket and at the connector", count _ends == 2 && { [_ends select 0, _case] call autotest_relayPortable_fnc_atSocket }
                && { (_ends select 1) vectorDistance _expected < 0.15 }, [_ends, _caseEnd, _expected]] call autotest_fnc_check;
            // a tense rope has no detour and, with a mast, no sag; the detour over the segments comes out a bit too short
            private _straight = _expected vectorDistance _caseEnd;
            diag_log text format ["[autotest] cable %1: segments above the ground %2", _title, (ropeSegments _rope) apply { (getPosWorld _x select 2) - (getTerrainHeightASL getPosWorld _x) }];
            ([_rope, _caseEnd, _expected] call autotest_relayPortable_fnc_slack) params ["_detour", "_sag"];
            [_title + ": the rope hangs loose", _detour > ((0.15 * _straight) min 0.25) && { _class == "vhf30108spike" || { _sag > 0.5 } }, [_detour, _sag]] call autotest_fnc_check;
            private _above = (_expected select 2) - (getTerrainHeightASL _expected);
            [_title + ": height above the ground", abs (_above - _height) < 0.1, [_above, _height]] call autotest_fnc_check;
            [_title + ": longer than the way between its ends", ropeLength _rope > _straight + 0.5 && { ropeLength _rope < _straight + 2 }, [ropeLength _rope, _straight]] call autotest_fnc_check;

            [_case] call acrex_racks_fnc_removeCable;
            private _gone = [{ _this findIf { !isNull _x } == -1 }, 3, [_rope, _atGsa, _atCase]] call autotest_fnc_waitFor;
            [_title + ": nothing left after removeCable", _gone, [_rope, _atGsa, _atCase]] call autotest_fnc_check;
            { deleteVehicle _x } forEach [_case, _gsa];
            uiSleep 0.1;
        } forEach [
            ["without mast, 2 m away", "vhf30108spike", 2, [0, 0, 1], 0.03],
            ["without mast", "vhf30108spike", 5, [0, 0, 1], 0.03],
            ["without mast, 9.9 m away", "vhf30108spike", 9.9, [0, 0, 1], 0.03],
            ["with mast, 2 m away", "vhf30108Item", 2, [0, 0, 1], 4.13],
            ["with mast", "vhf30108Item", 5, [0, 0, 1], 4.13],
            ["with mast, 9.9 m away", "vhf30108Item", 9.9, [0, 0, 1], 4.13]
        ];
    }, 120],

    ["Cable: stays as it is while the case rests, laid again when the case has been moved", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 380, 0]);
        player setPosASL _pos;
        private _case = [player, "acrex_relay_portable_deployed_olive", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
        private _ready = [_case] call autotest_relayPortable_fnc_ready;
        ["case ready within 60 s", _ready] call autotest_fnc_check;
        private _radio = [_ctx] call autotest_relayPortable_fnc_radio;
        if (_radio isEqualTo "") exitWith {};
        [_case, _radio] call autotest_relayPortable_fnc_mount;
        // ACRE2 looks the radios up once a second
        private _known = [{ ([_this select 0] call acre_sys_radio_fnc_getRadioObject) in [player, _this select 1] }, 15, [_radio, _case]] call autotest_fnc_waitFor;
        ["ACRE2 knows the radio's object", _known] call autotest_fnc_check;
        ["connected", [_case, _gsa] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        private _fnc_cable = { (_this getVariable ["acrex_racks_cable", []]) params [["_rope", objNull], "", ["_atCase", objNull]]; [_rope, _atCase] };
        uiSleep 2;
        (_case call _fnc_cable) params ["_rope", "_atCase"];
        private _before = getPosWorld _atCase;
        uiSleep 20;
        ["case at rest for 20 s: the same rope", !isNull _rope && { (_case call _fnc_cable) isEqualTo [_rope, _atCase] }, [_rope, _case call _fnc_cable]] call autotest_fnc_check;
        ["case at rest for 20 s: cable end has not moved", getPosWorld _atCase vectorDistance _before < 0.02, [_before, getPosWorld _atCase]] call autotest_fnc_check;
        // a cable end that isn't attached falls through the ground as soon as something wakes it up
        ["cable end attached to the case", attachedTo _atCase, _case] call autotest_fnc_checkEqual;
        _atCase awake true;
        _atCase setVelocity [0, 0, -0.2];
        uiSleep 3;
        ["woken up: cable end still at the socket", [getPosWorld _atCase, _case] call autotest_relayPortable_fnc_atSocket, [getPosWorld _atCase, [_case] call autotest_relayPortable_fnc_socket]] call autotest_fnc_check;
        ([_rope, [_case] call autotest_relayPortable_fnc_socket, _gsa modelToWorldWorld ([_gsa] call acrex_racks_fnc_getConnectorPos)]
            call autotest_relayPortable_fnc_slack) params ["_restDetour", "_restSag"];
        ["attached: the rope still hangs loose", _restDetour > 0.5 && { _restSag > 0.5 }, [_restDetour, _restSag]] call autotest_fnc_check;

        // carried (ACE attaches it to the player): not laid again before it is put down
        private _place = getPosASL _case;
        _case attachTo [player, [0, 1.2, 0.6]];
        uiSleep 3;
        ["case carried: the same rope", (_case call _fnc_cable) select 0, _rope] call autotest_fnc_checkEqual;
        detach _case;
        _case setPosASL (_place vectorAdd [0, 1.5, 0]);
        _case setVectorDirAndUp [[0, 1, 0], [0, 0, 1]];
        private _laid = [{
            params ["_case", "_rope", "_fnc_cable"];
            (_case call _fnc_cable) params ["_new", "_atCase"];
            !isNull _new && { _new isNotEqualTo _rope } && { [getPosWorld _atCase, _case] call autotest_relayPortable_fnc_atSocket }
        }, 5, [_case, _rope, _fnc_cable]] call autotest_fnc_waitFor;
        ["case put down 1.5 m further: cable laid again within 5 s", _laid, [getPosASL _case, _case call _fnc_cable]] call autotest_fnc_check;
        ["case still connected to its ground spike", [_case] call acrex_racks_fnc_getExternalAntenna, _gsa] call autotest_fnc_checkEqual;
        uiSleep 4;
        ([(_case call _fnc_cable) select 0, [_case] call autotest_relayPortable_fnc_socket, _gsa modelToWorldWorld ([_gsa] call acrex_racks_fnc_getConnectorPos)]
            call autotest_relayPortable_fnc_slack) params ["_detour", "_sag"];
        ["cable laid again: the rope hangs loose", _detour > 0.5 && { _sag > 0.5 }, [_detour, _sag]] call autotest_fnc_check;

        // players have joined: every cable is laid again, once for all who come shortly after each other.
        // 0: seconds between the reports, 1: number of reports, 2: seconds to watch. Returns [second, rope] for each new one
        private _fnc_join = {
            params ["_pause", "_number", "_time"];
            private _ropes = [[0, (_case call _fnc_cable) select 0]];
            private _start = CBA_missionTime;
            private _sent = 0;
            while { CBA_missionTime - _start < _time } do {
                if (_sent < _number && { CBA_missionTime - _start >= _sent * _pause }) then {
                    ["acrex_racks_joined", []] call CBA_fnc_serverEvent;
                    _sent = _sent + 1;
                };
                private _now = (_case call _fnc_cable) select 0;
                if (_now isNotEqualTo ((_ropes select -1) select 1)) then { _ropes pushBack [CBA_missionTime - _start, _now] };
                uiSleep 0.1;
            };
            _ropes select [1]
        };
        private _last = (_case call _fnc_cable) select 0;
        private _joined = [0.8, 6, 14] call _fnc_join;
        ["six players within 4 s: the cable is laid again once", count _joined, 1] call autotest_fnc_checkEqual;
        private _second = (_joined param [0, [-1]]) select 0;
        ["and 3 s after the last one", _second > 6.5 && { _second < 8.5 }, _second] call autotest_fnc_check;
        ["the old cable is gone", isNull _last && { !isNull ((_case call _fnc_cable) select 0) }, [_last, _case call _fnc_cable]] call autotest_fnc_check;
        // one every 2 s: never a pause of 3 s
        _joined = [2, 9, 24] call _fnc_join;
        _second = (_joined param [0, [-1]]) select 0;
        ["a steady stream of players: laid again after 15 s at the latest", _second > 14 && { _second < 16.5 }, _joined apply { _x select 0 }] call autotest_fnc_check;
        ["and once more after the last one", count _joined, 2] call autotest_fnc_checkEqual;
        uiSleep 4;
        ["player joined: its end is attached to the case again", attachedTo ((_case call _fnc_cable) select 1), _case] call autotest_fnc_checkEqual;
        ([(_case call _fnc_cable) select 0, [_case] call autotest_relayPortable_fnc_socket, _gsa modelToWorldWorld ([_gsa] call acrex_racks_fnc_getConnectorPos)]
            call autotest_relayPortable_fnc_slack) params ["_detour2", "_sag2"];
        ["player joined: the rope hangs loose", _detour2 > 0.5 && { _sag2 > 0.5 }, [_detour2, _sag2]] call autotest_fnc_check;

        // the ground spike deleted, then the case: no cable left
        private _cables = { count allMissionObjects "acre_sys_core_connectorHelper" };
        deleteVehicle _gsa;
        [{ call _this == 0 }, 5, _cables] call autotest_fnc_waitFor;
        ["ground spike deleted: no cable left within 5 s", call _cables, 0] call autotest_fnc_checkEqual;
        private _gsa2 = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
        ["connected to another one", [_case, _gsa2] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        [_case] call acrex_racks_fnc_disconnectServer;
        // deleted objects are gone in the next frame
        [{ call _this == 0 }, 2, _cables] call autotest_fnc_waitFor;
        ["disconnected: no cable left within 2 s", call _cables, 0] call autotest_fnc_checkEqual;
        ["connected again", [_case, _gsa2] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        [_case, _radio] call autotest_relayPortable_fnc_take;
        ["radio back with the player", [{ _this in ([] call acre_api_fnc_getCurrentRadioList) }, 10, _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
        deleteVehicle _case;
        [{ call _this == 0 }, 5, _cables] call autotest_fnc_waitFor;
        ["case deleted: no cable left within 5 s", call _cables, 0] call autotest_fnc_checkEqual;
        deleteVehicle _gsa2;
        player setPosASL AGLToASL ORIGIN;
    }, 180],

    ["Tuned: the case forwards the channel of the radio on its ground spike, a second radio is refused", {
        params ["_ctx"];
        private _radio = [_ctx] call autotest_relayPortable_fnc_radio;
        if (_radio isEqualTo "") exitWith {};
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 240, 0]);
        player setPosASL _pos;
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
        // as the 3DEN attributes do
        private _case = createVehicle ["acrex_relay_portable_deployed_sand", ASLToATL (_pos vectorAdd [2, 0, 0]), [], 0, "CAN_COLLIDE"];
        _case setVariable ["acrex_relay_portable_radio", "ACRE_PRC148", true];
        _case setVariable ["acrex_relay_portable_channel", 3, true];
        _case setVariable ["acrex_relay_portable_connectAtStart", true, true];
        _case setVariable ["acrex_relay_portable_mode", "relay", true];
        _case setVariable ["acrex_relay_mode", "tuned", true];
        private _ready = [{
            params ["_case"];
            _this call autotest_relayPortable_fnc_hasAntenna && { ([([_case] call acrex_racks_fnc_getRadios) param [0, ""]] call acre_api_fnc_getRadioChannel) == 3 }
        }, 60, [_case, _gsa]] call autotest_fnc_waitFor;
        ["connected and on its channel within 60 s", _ready] call autotest_fnc_check;
        if (!_ready) exitWith { { deleteVehicle _x } forEach [_case, _gsa] };
        uiSleep 1.2;

        private _relay = [_case] call autotest_relayPortable_fnc_relay;
        private _p148 = ([_case] call acrex_racks_fnc_getRadios) param [0, ""];
        private _fnc_frequency = { ([_this, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX" };
        private _fnc_forward = { private _f = [_relay, _this, "", ""] call acrex_relay_fnc_getForwardRadio; if (isNil "_f") then { "none" } else { _f } };
        ["mode of the case", _relay get "mode", "tuned"] call autotest_fnc_checkEqual;
        ["PRC-148 on channel 3", [[_p148] call acre_api_fnc_getBaseRadio, [_p148] call acre_api_fnc_getRadioChannel], ["ACRE_PRC148", 3]] call autotest_fnc_checkEqual;
        private _f3 = _p148 call _fnc_frequency;
        ["its frequency is forwarded", _f3 call _fnc_forward, toLower _p148] call autotest_fnc_checkEqual;
        private _f152 = _radio call _fnc_frequency;
        ["another one isn't", [_f152 != _f3, _f152 call _fnc_forward], [true, "none"]] call autotest_fnc_checkEqual;

        // a second radio: the slot is taken
        [_case, true] call acrex_relay_portable_fnc_setLid;
        uiSleep 0.5;
        ["second radio: refused", [player, _case, 0, _radio] call acrex_racks_fnc_mountRadioServer, false] call autotest_fnc_checkEqual;
        uiSleep 1;
        ["it stays with the player", _radio in ([] call acre_api_fnc_getCurrentRadioList)] call autotest_fnc_check;
        ["only the connected radio is in the case", [_case] call acrex_racks_fnc_getRadios, [_p148]] call autotest_fnc_checkEqual;
        ["still connected", [_case] call acrex_racks_fnc_getExternalAntenna, _gsa] call autotest_fnc_checkEqual;
        uiSleep 1.2;
        ["its frequency is still forwarded", _f3 call _fnc_forward, toLower _p148] call autotest_fnc_checkEqual;
        private _status = [_case] call acrex_relay_fnc_getRelayStatus;
        ["status: radio, forwards", [_status get "works", _status get "radio", _status get "forwards"], [true, toLower _p148, [[_f3, _f3]]]] call autotest_fnc_checkEqual;

        // a player changes the channel
        [_p148, 5] call acre_api_fnc_setRadioChannel;
        uiSleep 0.6;
        ["channel 5: the new frequency is forwarded, the old one isn't", [(_p148 call _fnc_frequency) call _fnc_forward, _f3 call _fnc_forward], [toLower _p148, "none"]] call autotest_fnc_checkEqual;

        // disconnected: goes on over the radio's own antenna
        [_case] call acrex_racks_fnc_disconnectServer;
        uiSleep 1.2;
        _status = [_case] call acrex_relay_fnc_getRelayStatus;
        private _f5 = _p148 call _fnc_frequency;
        ["without a ground spike: forwards the same over its own antenna", [_status get "works", _status get "forwards", _status get "antenna", _status get "groundSpike"], [true, [[_f5, _f5]], "ACRE_100CM_VHF_TNC", objNull]] call autotest_fnc_checkEqual;
        // a radio that is off doesn't relay
        [_p148, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
        uiSleep 1.2;
        ["radio off: forwards nothing", [([_case] call acrex_relay_fnc_getRelayStatus) get "works", _f5 call _fnc_forward], [false, "none"]] call autotest_fnc_checkEqual;

        { deleteVehicle _x } forEach [_case, _gsa];
        player setPosASL AGLToASL ORIGIN;
    }, 120],

    ["Lid: only an open case gives its radio, the relay goes on with a closed one", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 280, 0]);
        player setPosASL _pos;
        private _case = [player, "acrex_relay_portable_deployed_olive", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
        // the menu offers this and nothing else, within 10 s
        private _fnc_wait = { [{ ([_this select 0] call autotest_relayPortable_fnc_menu) isEqualTo (_this select 1) }, 10, _this] call autotest_fnc_waitFor };
        private _radio = ["ACRE_PRC148"] call autotest_relayPortable_fnc_newRadio;
        ["PRC-148 has an ID", _radio isNotEqualTo ""] call autotest_fnc_check;
        private _fnc_offered = { private _menu = [_case] call autotest_relayPortable_fnc_menu; [toLower _radio in (_menu apply { toLower _x }), count _menu] };

        ["case ready within 60 s", [_case] call autotest_relayPortable_fnc_ready] call autotest_fnc_check;
        ["set up with an open lid: the menu offers the player's radio", (call _fnc_offered) select 0, [_case] call autotest_relayPortable_fnc_menu] call autotest_fnc_check;
        ["lid open", [{ _this animationSourcePhase "lid" == 1 }, 5, _case] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["empty slot", [_case] call autotest_relayPortable_fnc_mounts, ["empty"]] call autotest_fnc_checkEqual;
        // speaker and handset are in the lid and move with it
        private _fnc_height = { (_this selectionPosition ["speaker", "Memory"]) select 2 };
        ["the speaker is up in the open lid", _case call _fnc_height > 0.5, _case call _fnc_height] call autotest_fnc_check;
        ["the handset too", ((_case selectionPosition ["handset_point", "Memory"]) select 2) > 0.5, _case selectionPosition ["handset_point", "Memory"]] call autotest_fnc_check;

        [_case, false] call acrex_relay_portable_fnc_setLid;
        ["the speaker comes down with the lid", [{ (_this select 0) call (_this select 1) < 0.46 }, 5, [_case, _fnc_height]] call autotest_fnc_waitFor, _case call _fnc_height] call autotest_fnc_check;
        ["closed and empty: no menu", [_case, []] call _fnc_wait] call autotest_fnc_check;
        ["closed: the server refuses a radio too", [player, _case, 0, _radio] call acrex_racks_fnc_mountRadioServer, false] call autotest_fnc_checkEqual;
        [_case, true] call acrex_relay_portable_fnc_setLid;
        ["open again: the menu is back", [{ ([_this] call autotest_relayPortable_fnc_menu) isNotEqualTo [] }, 5, _case] call autotest_fnc_waitFor] call autotest_fnc_check;

        [_case, _radio] call autotest_relayPortable_fnc_mount;
        private _menu = [_case] call autotest_relayPortable_fnc_menu;
        ["with a radio: the menu has it, and no radio to mount", ["acre_sys_rack_mountedRadio" in _menu, _menu findIf { "_id_" in toLower _x }], [true, -1], _menu] call autotest_fnc_checkEqual;
        ["the slot shows its mount within 3 s", [{ ([_this] call autotest_relayPortable_fnc_mounts) isEqualTo ["prc148"] }, 3, _case] call autotest_fnc_waitFor, [_case] call autotest_relayPortable_fnc_mounts] call autotest_fnc_check;
        // a new radio first gets its ID: the server connects it a moment later
        [_case, _gsa] call acrex_racks_fnc_connectServer;
        ["connected", [{ ([_this select 0] call acrex_racks_fnc_getExternalAntenna) isEqualTo (_this select 1) }, 12, [_case, _gsa]] call autotest_fnc_waitFor] call autotest_fnc_check;
        private _relay = [_case] call autotest_relayPortable_fnc_relay;
        ["relay works", [{ [_this, "", ""] call acrex_relay_fnc_isRelayUsable }, 5, _relay] call autotest_fnc_waitFor] call autotest_fnc_check;
        private _frequency = ([_radio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX";

        ["in Relay Mode nobody can use the radio", [_radio] call autotest_racks_fnc_accessible, false] call autotest_fnc_checkEqual;
        [_case, 0, "operator"] call acrex_racks_fnc_setMode;
        [_case, player, _radio] call acre_sys_rack_fnc_startUsingMountedRadio;
        ["player uses the radio", toLower _radio in (ACRE_ACCESSIBLE_RACK_RADIOS apply { toLower _x })] call autotest_fnc_check;
        uiSleep 2.5;
        ["still uses it after 2.5 s", toLower _radio in (ACRE_ACCESSIBLE_RACK_RADIOS apply { toLower _x })] call autotest_fnc_check;

        [_case, false] call acrex_relay_portable_fnc_setLid;
        ["lid closed: the player loses the radio within 5 s", [{ !(_this in ((ACRE_ACCESSIBLE_RACK_RADIOS + ACRE_HEARABLE_RACK_RADIOS) apply { toLower _x })) }, 5, toLower _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["lid closed: no menu", [_case, []] call _fnc_wait] call autotest_fnc_check;
        uiSleep 2;
        ["lid closed: the lid is shut", _case animationSourcePhase "lid", 0] call autotest_fnc_checkEqual;
        [_case, 0, "relay"] call acrex_racks_fnc_setMode;
        ["in Relay Mode again: the relay works within 5 s", [{ [[_this] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable }, 5, _case] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["lid closed: radio and connection stay", [[_case] call acrex_racks_fnc_getRadios, [_case] call acrex_racks_fnc_getExternalAntenna], [[_radio], _gsa]] call autotest_fnc_checkEqual;
        ["lid closed: the relay works", [[_case] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable] call autotest_fnc_check;
        private _forward = [[_case] call autotest_relayPortable_fnc_relay, _frequency, "", ""] call acrex_relay_fnc_getForwardRadio;
        ["lid closed: the relay forwards", if (isNil "_forward") then { "none" } else { _forward }, toLower _radio] call autotest_fnc_checkEqual;
        ["lid closed: cannot be packed with the radio", [player, _case] call acrex_relay_portable_fnc_packServer, false] call autotest_fnc_checkEqual;

        [_case, true] call acrex_relay_portable_fnc_setLid;
        ["open: the radio is in the menu again", [{ "acre_sys_rack_mountedRadio" in ([_this] call autotest_relayPortable_fnc_menu) }, 5, _case] call autotest_fnc_waitFor] call autotest_fnc_check;
        // in the moment after it the slot isn't free yet: the server says so
        private _messages = [];
        autotest_relayPortable_messages = _messages;
        private _handler = ["acrex_racks_notify", { autotest_relayPortable_messages pushBack (_this select 0) }] call CBA_fnc_addEventHandler;
        private _again = true;
        isNil { [player, _case, 0, _radio] call acrex_racks_fnc_takeRadioServer; _again = [player, _case, 0, _radio] call acrex_racks_fnc_mountRadioServer };
        ["acrex_racks_notify", _handler] call CBA_fnc_removeEventHandler;
        ["mounted again in the same moment: refused, with its own message", [_again, _messages], [false, ["STR_acrex_racks_slotClearing"]]] call autotest_fnc_checkEqual;
        ["free again, and the radio with the player, within 5 s", [{ (((_this select 0) getVariable "acrex_racks_slots") select 0 select 2) == 0 && { toLower (_this select 1) in ((items player) apply { toLower _x }) } }, 5, [_case, _radio]] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["radio taken out: the slot shows empty within 3 s", [{ ([_this] call autotest_relayPortable_fnc_mounts) isEqualTo ["empty"] }, 3, _case] call autotest_fnc_waitFor, [_case] call autotest_relayPortable_fnc_mounts] call autotest_fnc_check;
        ["and the menu offers the radio again", (call _fnc_offered) select 0] call autotest_fnc_check;
        player removeItem _radio;
        { deleteVehicle _x } forEach [_case, _gsa];
        player setPosASL AGLToASL ORIGIN;
    }, 180],

    ["The PRC-77 and SEM 70: in the case with their mount, and on a ground spike", {
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 290, 0]);
        player setPosASL _pos;
        private _case = [player, "acrex_relay_portable_deployed_olive", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
        ["case ready within 60 s", [_case] call autotest_relayPortable_fnc_ready] call autotest_fnc_check;
        {
            _x params ["_class", "_mount"];
            private _radio = [_class] call autotest_relayPortable_fnc_newRadio;
            [_class + ": mounted", [_case, _radio] call autotest_relayPortable_fnc_mount] call autotest_fnc_check;
            [_class + ": its mount shows within 3 s", [{ ([_this select 0] call autotest_relayPortable_fnc_mounts) isEqualTo [_this select 1] }, 3, [_case, _mount]] call autotest_fnc_waitFor, [_case] call autotest_relayPortable_fnc_mounts] call autotest_fnc_check;
            [_class + ": connected to the ground spike", [_case, _gsa] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
            [_class + ": it has the antenna within 5 s", [{ ([_this select 0] call acrex_racks_fnc_getRadioAntenna) isEqualTo (_this select 1) }, 5, [_radio, _gsa]] call autotest_fnc_waitFor] call autotest_fnc_check;
            ["relay works with " + _class, [{ [[_this] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable }, 5, _case] call autotest_fnc_waitFor] call autotest_fnc_check;
            [_case] call acrex_racks_fnc_disconnectServer;
            [_class + ": taken out", [_case, _radio] call autotest_relayPortable_fnc_take] call autotest_fnc_check;
            player removeItem _radio;
        } forEach [["ACRE_PRC77", "prc77"], ["ACRE_SEM70", "sem70"]];

        // the relay has the name of the rack
        [_case, "Tower North"] call acrex_racks_fnc_setName;
        ["the relay has the station name", ([_case] call autotest_relayPortable_fnc_relay) get "name", "Tower North"] call autotest_fnc_checkEqual;
        ["in Relay Mode the relay is on", ([_case] call autotest_relayPortable_fnc_relay) get "active"] call autotest_fnc_check;
        [_case, 0, "operator"] call acrex_racks_fnc_setMode;
        ["in Radio Operator Mode it is off", ([_case] call autotest_relayPortable_fnc_relay) get "active", false] call autotest_fnc_checkEqual;
        { deleteVehicle _x } forEach [_case, _gsa];
        player setPosASL AGLToASL ORIGIN;
    }, 150],

    ["Cases for one kind of radio: only that one fits, its mount always shows, other radios at start are ignored", {
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 300, 0]);
        player setPosASL _pos;
        private _cases = FIXED apply {
            private _case = [player, "acrex_relay_portable_deployed_" + (_x select 0), _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
            // as a 3DEN attribute that doesn't fit
            _case setVariable ["acrex_relay_portable_radio", "ACRE_PRC77", true];
            _pos = _pos vectorAdd [0, 3, 0];
            _case
        };
        {
            private _case = _cases select _forEachIndex;
            _x params ["_name", "_radio", "_mount"];
            [_name + ": ready within 60 s", [_case] call autotest_relayPortable_fnc_ready] call autotest_fnc_check;
            [_name + ": takes its own radio only", ["ACRE_PRC117F", "ACRE_PRC152", "ACRE_PRC148", "ACRE_PRC77", "ACRE_SEM70"] select { [_case, _x] call acrex_racks_fnc_isRadioAllowed }, [_radio]] call autotest_fnc_checkEqual;
            [_name + ": no radio", [_case] call acrex_racks_fnc_getRadios, [""]] call autotest_fnc_checkEqual;
            [{ ([_this select 0] call autotest_relayPortable_fnc_mounts) isEqualTo [_this select 1] }, 5, [_case, _mount]] call autotest_fnc_waitFor;
            [_name + ": its mount shows without a radio", [_case] call autotest_relayPortable_fnc_mounts, [_mount]] call autotest_fnc_checkEqual;
        } forEach FIXED;
        { deleteVehicle _x } forEach _cases;
        player setPosASL AGLToASL ORIGIN;
    }, 120],

    ["One player carries case, PRC-117F and ground spike with mast: which backpack", {
        params ["_ctx"];
        private _masses = ["acrex_relay_portable_case_olive", "ACRE_PRC117F", "ACRE_VHF30108", "ACRE_VHF30108SPIKE", "ACRE_VHF30108MAST"] apply {
            private _cfg = configFile >> "CfgWeapons" >> _x;
            private _mass = getNumber (_cfg >> "ItemInfo" >> "mass");
            [_x, if (_mass > 0) then { _mass } else { getNumber (_cfg >> "WeaponSlotsInfo" >> "mass") }]
        };
        [format ["masses: %1", _masses]] call autotest_fnc_log;

        private _unit = createAgent ["B_Soldier_F", ORIGIN vectorAdd [30, -30, 0], [], 0, "CAN_COLLIDE"];
        removeAllWeapons _unit;
        [format ["soldier: uniform %1 (%2), vest %3 (%4)", uniform _unit, maxLoad uniformContainer _unit, vest _unit, maxLoad vestContainer _unit]] call autotest_fnc_log;

        // one of each size that can be in the arsenal
        private _sizes = createHashMap;
        {
            private _load = getNumber (_x >> "maximumLoad");
            if !(_load in _sizes) then { _sizes set [_load, []] };
            (_sizes get _load) pushBack configName _x;
        } forEach ("getNumber (_x >> 'isbackpack') == 1 && { getNumber (_x >> 'scope') == 2 } && { getNumber (_x >> 'maximumLoad') > 0 } && { !isClass (_x >> 'assembleInfo') || { getText (_x >> 'assembleInfo' >> 'assembleTo') == '' } }" configClasses (configFile >> "CfgVehicles"));
        private _loads = keys _sizes;
        _loads sort true;
        private _smallest = -1;
        {
            private _load = _x;
            private _class = (_sizes get _load) select 0;
            private _whole = [_unit, _class, ["acrex_relay_portable_case_olive", "ACRE_VHF30108", "ACRE_PRC117F"]] call autotest_relayPortable_fnc_fits;
            private _split = [_unit, _class, ["acrex_relay_portable_case_olive", "ACRE_PRC117F", "ACRE_VHF30108MAST", "ACRE_VHF30108SPIKE"]] call autotest_relayPortable_fnc_fits;
            [format ["backpack size %1: all three %2, with mast and spike apart %3 | %4 backpacks: %5", _load, _whole, _split, count (_sizes get _load), (_sizes get _load) select [0, 6]]] call autotest_fnc_log;
            if (_whole && { _smallest < 0 }) then { _smallest = _load };
        } forEach _loads;
        deleteVehicle _unit;
        ["a backpack in the game carries all three", _smallest > 0] call autotest_fnc_check;
        [format ["smallest backpack for all three: %1", _smallest]] call autotest_fnc_log;
        if (_smallest > 0) then { _ctx set ["bigBackpack", (_sizes get _smallest) select 0] };
    }, 60],

    ["The player's way: carry, deploy, ground spike with mast, PRC-117F in, connect, relay, and everything back", {
        params ["_ctx"];
        private _backpack = _ctx getOrDefault ["bigBackpack", ""];
        if (_backpack isEqualTo "") exitWith { ["no backpack carries all three items"] call autotest_fnc_skip };
        private _model = acre_sys_signal_signalModel;
        private _maxRelays = acrex_relay_set_maxRelays;
        acre_sys_signal_signalModel = 2;
        ["acrex_relay_set_maxRelays", 1, 0, "server"] call CBA_settings_fnc_set;
        private _fnc_do = autotest_relayPortable_fnc_action;
        private _fnc_choose = autotest_relayPortable_fnc_choose;
        private _self = configFile >> "CfgVehicles" >> "CAManBase" >> "ACE_SelfActions" >> "ACE_Equipment";

        // two PRC-152 on the ground, the sender 60 m from here and the receiver 6.8 km away on the other side: with little
        // power the sender only reaches the case. Not the case in the middle: on flat ground that gains hardly anything
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 330, 0]);
        player setPosASL _pos;
        player setDir 0;
        removeBackpackGlobal player;
        player addBackpackGlobal _backpack;
        private _ends = [[40, -45, 0], [-4500, 5070, 0]] apply {
            private _radio = ["ACRE_PRC152"] call autotest_relayPortable_fnc_newRadio;
            private _holder = objNull;
            isNil {
                _holder = createVehicle ["GroundWeaponHolder", ASLToATL (_pos vectorAdd _x), [], 0, "CAN_COLLIDE"];
                _holder addItemCargoGlobal [_radio, 1];
                player removeItem _radio;
            };
            [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 20, [_radio, _holder]] call autotest_fnc_waitFor;
            [_radio, _holder]
        };
        private _tx = (_ends select 0) select 0;
        private _rx = (_ends select 1) select 0;
        ["two PRC-152 with IDs", _tx isNotEqualTo "" && { _rx isNotEqualTo "" }, [_tx, _rx]] call autotest_fnc_check;
        private _frequency = ([_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX";
        // [[quality, dBm], ID of the relay] as ACRE2 asks for it, with 1 microwatt so the direct way is too weak
        private _fnc_measure = {
            acrex_relay_trackRelayUse = true;
            missionNamespace setVariable [_tx + "_running_count", 0];
            missionNamespace setVariable [_tx + "_best_signal", -992];
            missionNamespace setVariable [_tx + "_best_ant", ""];
            private _result = [0, -992];
            for "_i" from 1 to 14 do {
                isNil { _result = [_frequency, 0.001, _rx, _tx] call acrex_relay_fnc_getSignal };
                uiSleep 0.25;
            };
            [_result, acrex_relay_lastRelayUse getOrDefault [_tx + ">" + _rx, "?"]]
        };

        // 1: carry
        private _radio = ["ACRE_PRC117F"] call autotest_relayPortable_fnc_newRadio;
        player addItem "acrex_relay_portable_case_olive";
        player addItem "ACRE_VHF30108";
        private _fnc_has = { ["acrex_relay_portable_case_olive", "ACRE_VHF30108", _radio] select { !(toLower _x in ((items player) apply { toLower _x })) } };
        ["1 the player carries case, ground spike with mast and PRC-117F in " + _backpack, [_radio isNotEqualTo "", call _fnc_has], [true, []]] call autotest_fnc_checkEqual;

        // 2: deploy the case, with its progress bar
        private _cases = { (nearestObjects [player, ["acrex_relay_portable_base"], 10]) };
        ["2 action Deploy relay case", [_self >> "acrex_relay_portable_deploy", player, "condition"] call _fnc_do] call autotest_fnc_check;
        private _list = [_self >> "acrex_relay_portable_deploy", player, "insertChildren"] call _fnc_do;
        ["2 the case is in its list", [_list, "acrex_relay_portable_case_olive", player] call _fnc_choose] call autotest_fnc_check;
        private _until = diag_tickTime + 45;
        private _start = CBA_missionTime;
        private _bar = [];
        waitUntil {
            uiSleep 0.5;
            _bar pushBack [(CBA_missionTime - _start) toFixed 1, isNull (uiNamespace getVariable ["ace_common_ctrlProgressBar", controlNull]), ACE_player isEqualTo player, [player, "acrex_relay_portable_case_olive"] call acrex_relay_portable_fnc_canDeploy, [player, objNull, []] call ace_common_fnc_canInteractWith];
            (call _cases) isNotEqualTo [] || { diag_tickTime > _until }
        };
        [format ["progress bar [time, gone, ACE's player, can deploy, can interact]: %1 ... %2", _bar select [0, 8], _bar select [(count _bar - 4) max 0, 4]]] call autotest_fnc_log;
        private _case = (call _cases) param [0, objNull];
        ["2 case stands within 45 s", !isNull _case] call autotest_fnc_check;
        if (isNull _case) exitWith {};
        ["2 the item is gone, the lid is open", ["acrex_relay_portable_case_olive" in items player, _case getVariable ["acrex_relay_portable_lidOpen", false]], [false, true]] call autotest_fnc_checkEqual;
        private _actions = configOf _case >> "ACE_Actions" >> "ACE_MainActions";
        ["2 not connectable yet", [_actions >> "acrex_relay_portable_connect", _case, "condition"] call _fnc_do, false] call autotest_fnc_checkEqual;

        // 3: the ground spike with mast, with ACRE2's action
        player setDir 90;
        ["3 ACRE2's action for the ground spike with mast", [_self >> "acre_sys_gsa_placeSpikeMast", player, "condition"] call _fnc_do] call autotest_fnc_check;
        [_self >> "acre_sys_gsa_placeSpikeMast", player, "statement"] call _fnc_do;
        private _fnc_spikes = { nearestObjects [player, ["vhf30108Item"], 10] };
        ["3 it stands within 5 s", [{ (call _this) isNotEqualTo [] }, 5, _fnc_spikes] call autotest_fnc_waitFor] call autotest_fnc_check;
        private _gsa = (call _fnc_spikes) param [0, objNull];
        ["3 the item is gone", "ACRE_VHF30108" in items player, false] call autotest_fnc_checkEqual;

        // 4: the radio, over the menu Racks
        ["4 case ready within 60 s", [_case, false] call autotest_relayPortable_fnc_ready] call autotest_fnc_check;
        private _before = call _fnc_measure;
        ["4 without a connected case: no contact, no relay", [((_before select 0) select 0) < 0.1, _before select 1], [true, ""]] call autotest_fnc_checkEqual;
        private _fnc_menu = { [_actions >> "acre_sys_rack_racks", _case, "insertChildren"] call _fnc_do };
        private _radios = call _fnc_menu;
        // the player may carry other radios that fit, from the tests before
        private _offered = _radios apply { toLower ((_x select 0) select 0) };
        ["4 the menu offers the PRC-117F and the station name, otherwise only radios of the player", [
            toLower _radio in _offered, "acrex_racks_rename" in _offered,
            _offered - ["acrex_racks_rename"] - ((items player) apply { toLower _x })
        ], [true, true, []]] call autotest_fnc_checkEqual;
        ["4 mount it", [_radios, _radio, _case] call _fnc_choose] call autotest_fnc_check;
        ["4 it is in the case within 10 s", [{ ([_this select 0] call acrex_racks_fnc_getRadios) isEqualTo [_this select 1] }, 10, [_case, _radio]] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["4 the slot shows it within 5 s", [{ ([_this] call autotest_relayPortable_fnc_mounts) isEqualTo ["prc117f"] }, 5, _case] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["4 the menu has the mounted radio and no second place", [{ private _menu = [_this] call autotest_relayPortable_fnc_menu; "acre_sys_rack_mountedRadio" in _menu && { _menu findIf { "_id_" in toLower _x } == -1 } }, 5, _case] call autotest_fnc_waitFor, [_case] call autotest_relayPortable_fnc_menu] call autotest_fnc_check;
        ["4 a new PRC-117F is switched on", [_radio] call acrex_relay_fnc_isRadioOn] call autotest_fnc_check;

        // 5: connect
        ["5 action Connect to ground spike within 5 s", [{ _this call autotest_relayPortable_fnc_action }, 5, [_actions >> "acrex_relay_portable_connect", _case, "condition"]] call autotest_fnc_waitFor] call autotest_fnc_check;
        private _targets = [_actions >> "acrex_relay_portable_connect", _case, "insertChildren"] call _fnc_do;
        [format ["ground spikes offered: %1", _targets apply { (_x select 0) select 1 }]] call autotest_fnc_log;
        ["5 one ground spike offered", count _targets, 1] call autotest_fnc_checkEqual;
        [_targets, ((_targets select 0) select 0) select 0, _case] call _fnc_choose;
        ["5 connected within 12 s", [{ ([_this select 0] call acrex_racks_fnc_getExternalAntenna) isEqualTo (_this select 1) }, 12, [_case, _gsa]] call autotest_fnc_waitFor] call autotest_fnc_check;

        // in Radio Operator Mode it doesn't relay
        private _operator = call _fnc_measure;
        ["5 Radio Operator Mode: no contact over the case", [((_operator select 0) select 0) < 0.1, _operator select 1], [true, ""]] call autotest_fnc_checkEqual;
        ["5 switch to Relay Mode", [call _fnc_menu, "acrex_racks_switchMode", _case] call _fnc_choose] call autotest_fnc_check;
        ["5 in Relay Mode within 3 s", [{ ([_this] call acrex_racks_fnc_getMode) == "relay" }, 3, _case] call autotest_fnc_waitFor] call autotest_fnc_check;

        // 6: Check relay
        ["6 the relay uses the ground spike with mast", [_case, "ACRE_643CM_VHF_TNC"] call autotest_relayPortable_fnc_usesAntenna] call autotest_fnc_check;
        autotest_relayChecked = [];
        private _handler = ["acrex_relay_stationChecked", { autotest_relayChecked = [_this select 0, _this select 2] }] call CBA_fnc_addEventHandler;
        private _checks = _actions >> "acrex_relay_checks";
        ["6 submenu Checks with its three checks", [_checks >> "acrex_relay_check_hardware", _checks >> "acrex_relay_check_direct", _checks >> "acrex_relay_check_chained"] apply { [_x, _case, "condition"] call _fnc_do }, [true, true, true]] call autotest_fnc_checkEqual;
        [_checks >> "acrex_relay_check_hardware", _case, "statement"] call _fnc_do;
        [{ autotest_relayChecked isNotEqualTo [] }, 20] call autotest_fnc_waitFor;
        [format ["findings %1", autotest_relayChecked param [1, []]]] call autotest_fnc_log;
        ["6 Check hardware: radio, switched on, Relay Mode, antenna, all fine", (autotest_relayChecked param [1, []]) apply { _x select 0 }, [true, true, true, true]] call autotest_fnc_checkEqual;
        ["acrex_relay_stationChecked", _handler] call CBA_fnc_removeEventHandler;
        hint "";

        // 7: it relays, also with a closed lid
        private _id = ([_case] call autotest_relayPortable_fnc_relay) get "id";
        private _with = call _fnc_measure;
        [format ["signal of the pair: without %1, with the case %2", _before, _with]] call autotest_fnc_log;
        ["7 contact over the case", [((_with select 0) select 0) > 0.5 * (1 - acrex_relay_set_loss / 100), _with select 1], [true, _id]] call autotest_fnc_checkEqual;
        ["7 action Close lid", [_actions >> "acrex_relay_portable_closeLid", _case, "condition"] call _fnc_do] call autotest_fnc_check;
        [_actions >> "acrex_relay_portable_closeLid", _case, "statement"] call _fnc_do;
        ["7 lid closed within 3 s", [{ _this animationSourcePhase "lid" == 0 }, 3, _case] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["7 lid closed: nothing in the menu", call _fnc_menu, []] call autotest_fnc_checkEqual;
        _with = call _fnc_measure;
        ["7 contact over the closed case", [((_with select 0) select 0) > 0.5 * (1 - acrex_relay_set_loss / 100), _with select 1], [true, _id]] call autotest_fnc_checkEqual;

        // 8: everything back
        ["8 action Open lid", [_actions >> "acrex_relay_portable_openLid", _case, "condition"] call _fnc_do] call autotest_fnc_check;
        [_actions >> "acrex_relay_portable_openLid", _case, "statement"] call _fnc_do;
        ["8 action Disconnect ground spike", [_actions >> "acrex_relay_portable_disconnect", _case, "condition"] call _fnc_do] call autotest_fnc_check;
        [_actions >> "acrex_relay_portable_disconnect", _case, "statement"] call _fnc_do;
        [{ isNull ([_this] call acrex_racks_fnc_getExternalAntenna) }, 5, _case] call autotest_fnc_waitFor;
        private _after = call _fnc_measure;
        [format ["signal over the radio's own antenna: %1", _after]] call autotest_fnc_log;
        ["8 disconnected: the relay goes on over the radio's own antenna", [[_case, "ACRE_123CM_VHF_TNC"] call autotest_relayPortable_fnc_usesAntenna, [[_case] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable], [true, true]] call autotest_fnc_checkEqual;
        [{ ([_this] call autotest_relayPortable_fnc_menu) isNotEqualTo [] }, 5, _case] call autotest_fnc_waitFor;
        ["8 switch to Radio Operator Mode", [call _fnc_menu, "acrex_racks_switchMode", _case] call _fnc_choose] call autotest_fnc_check;
        [{ ([_this] call acrex_racks_fnc_getMode) == "operator" }, 3, _case] call autotest_fnc_waitFor;
        _after = call _fnc_measure;
        ["8 Radio Operator Mode: no contact again", [((_after select 0) select 0) < 0.1, _after select 1], [true, ""]] call autotest_fnc_checkEqual;
        _list = [call _fnc_menu, "acre_sys_rack_mountedRadio", _case, true] call _fnc_choose;
        ["8 take the radio out", [_list, "acre_sys_rack_unmount", _case] call _fnc_choose] call autotest_fnc_check;
        ["8 radio with the player within 10 s", [{ toLower _this in ((items player) apply { toLower _x }) }, 10, _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
        // a second player who took it out at the same moment
        private _second = [player, _case, 0, _radio] call acrex_racks_fnc_takeRadioServer;
        uiSleep 2;
        ["8 taken out once more: refused, still one radio", [_second, { "acre_prc117f" in toLower _x } count items player], [false, 1]] call autotest_fnc_checkEqual;

        private _pickUp = configOf _gsa >> "ACE_Actions" >> "ACE_MainActions" >> "ACRE_pickup";
        [_pickUp, _gsa, "statement"] call _fnc_do;
        ["8 ground spike with mast with the player within 5 s", [{ isNull _this && { "ACRE_VHF30108" in items player } }, 5, _gsa] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["8 action Pack up", [_actions >> "acrex_relay_portable_pack", _case, "condition"] call _fnc_do] call autotest_fnc_check;
        [_actions >> "acrex_relay_portable_pack", _case, "statement"] call _fnc_do;
        ["8 case packed within 25 s", [{ isNull _this }, 25, _case] call autotest_fnc_waitFor] call autotest_fnc_check;
        [{ "acrex_relay_portable_case_olive" in items player }, 5] call autotest_fnc_waitFor;
        ["8 the player has all three items again", call _fnc_has, []] call autotest_fnc_checkEqual;

        { deleteVehicle (_x select 1) } forEach _ends;
        removeBackpackGlobal player;
        player addBackpackGlobal "B_Kitbag_rgr";
        acre_sys_signal_signalModel = _model;
        ["acrex_relay_set_maxRelays", _maxRelays, 0, "server"] call CBA_settings_fnc_set;
        player setPosASL AGLToASL ORIGIN;
    }, 400]
]
