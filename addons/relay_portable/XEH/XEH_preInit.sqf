#include "..\script_component.hpp"

// the server keeps the deployed cases and their cables; clients send their actions as server events
if (isServer) then {
    // deployed cases, checked every CHECK_INTERVAL by acrex_relay_portable_fnc_checkCases
    GVAR(cases) = [];

    [ QGVAR(deploy),     { _this call FUNC(deployServer) } ]     call CBA_fnc_addEventHandler;
    [ QGVAR(pack),       { _this call FUNC(packServer) } ]       call CBA_fnc_addEventHandler;
    [ QGVAR(takeRadio),  { _this call FUNC(takeRadioServer) } ]  call CBA_fnc_addEventHandler;
    [ QGVAR(setLid),     { _this call FUNC(setLidServer) } ]     call CBA_fnc_addEventHandler;
    [ QGVAR(connect),    { _this call FUNC(connectServer) } ]    call CBA_fnc_addEventHandler;
    [ QGVAR(disconnect), { _this call FUNC(disconnectServer) } ] call CBA_fnc_addEventHandler;
    // a player has joined (XEH_postInit): the cables once for all who join shortly after each other, e.g. at mission start
    GVAR(joins) = []; // [time of the first one, time of the last one], [] while nobody waits
    [ QGVAR(joined), {
        if (GVAR(joins) isNotEqualTo []) exitWith { GVAR(joins) set [1, CBA_missionTime] };
        GVAR(joins) = [CBA_missionTime, CBA_missionTime];
        [{
            GVAR(joins) params ["_first", "_last"];
            CBA_missionTime - _last >= JOIN_DELAY || { CBA_missionTime - _first >= JOIN_DELAY_MAX }
        }, {
            GVAR(joins) = [];
            [] call FUNC(renewCables);
        }] call CBA_fnc_waitUntilAndExecute;
    } ] call CBA_fnc_addEventHandler;

    // ACRE2 connects a case radio itself after a mast change (sys_gsa fnc_handleMast); this handler runs right after
    // ACRE2's own one, before ACRE2's player-based check can drop the connection
    [ "acre_sys_gsa_connectGsa", { _this call FUNC(handleConnect) } ] call CBA_fnc_addEventHandler;
    // when a case lost its ground spike: a mast change disconnects the old one right before it connects the new one
    [ "acre_sys_gsa_disconnectGsa", {
        params ["_gsa"];
        {
            private _spike = _x getVariable [QGVAR(groundSpike), []];
            if (_spike isNotEqualTo [] && { (_spike select 0) isEqualTo _gsa }) then { _spike set [4, CBA_missionTime] };
        } forEach GVAR(cases);
    } ] call CBA_fnc_addEventHandler;
};

// the case classes have their own action "Racks" (acrex_relay_portable_fnc_rackActions). ACRE2 adds its one once per class
// (sys_rack fnc_initActionVehicle) and leaves out the classes in this list
if (hasInterface) then {
    {
        acre_sys_rack_initializedVehicleClasses pushBackUnique configName _x;
    } forEach (QUOTE(getNumber (_x >> QQGVAR(isCase)) == 1) configClasses (configFile >> "CfgVehicles"));
};

// racks of a relay case: their states (which radio is mounted) go to the server at once (acrex_relay_portable_fnc_checkCases)
[ QGVAR(racksAdded), {
    params ["_racks"];
    { [_x] call acre_sys_data_fnc_addHighPriorityId } forEach _racks;
} ] call CBA_fnc_addEventHandler;

// the radio in the slot and the lid (acrex_relay_portable_fnc_updateCase)
[ QGVAR(showCase), { _this call FUNC(showCase) } ] call CBA_fnc_addEventHandler;

// messages from the server to the player who used a case action: the server sends the key, so that every player reads
// them in their own language
[ QGVAR(notify), { [localize (_this select 0)] call CBA_fnc_notify } ] call CBA_fnc_addEventHandler;

// [ground spike] ACRE2's player cable of this machine starts from (sys_core fnc_handleConnectorRope, type 1), [] without
GVAR(acreCableGroundSpike) = [];
[ "acre_sys_core_handleConnectorRopeEvent", {
    params ["_state", ["_type", 0], ["_from", objNull]];
    GVAR(acreCableGroundSpike) = [[], [_from]] select (_state && { _type == 1 });
} ] call CBA_fnc_addEventHandler;

// ACRE2's player cable to a ground spike that a relay case took over (acrex_relay_portable_fnc_adoptConnection); a
// cable from another ground spike stays. The ground spike can already be deleted here (null), then the cable goes too
[ QGVAR(dropAcreCable), {
    params ["_gsa"];
    if (GVAR(acreCableGroundSpike) isEqualTo [_gsa]) then {
        [ "acre_sys_core_handleConnectorRopeEvent", [false] ] call CBA_fnc_localEvent;
    };
} ] call CBA_fnc_addEventHandler;

// the packed-up case item for the player who packed it; to the ground at their feet when it does not fit
[ QGVAR(giveItem), {
    params ["_unit", "_item"];
    if (_unit canAdd _item) exitWith { _unit addItem _item; };
    private _holder = createVehicle ["GroundWeaponHolder", getPosATL _unit, [], 0, "CAN_COLLIDE"];
    _holder addItemCargoGlobal [_item, 1];
    [localize LSTRING(itemOnGround)] call CBA_fnc_notify;
} ] call CBA_fnc_addEventHandler;

// the radio from the rack (acrex_relay_portable_fnc_takeRadioServer); to the ground when there's no room any more
[ QGVAR(giveRadio), {
    params ["_unit", "_radio"];
    if (_unit canAdd _radio) exitWith { _unit addItem _radio; };
    private _holder = createVehicle ["GroundWeaponHolder", getPosATL _unit, [], 0, "CAN_COLLIDE"];
    _holder addItemCargoGlobal [_radio, 1];
    [localize LSTRING(radioOnGround)] call CBA_fnc_notify;
} ] call CBA_fnc_addEventHandler;
