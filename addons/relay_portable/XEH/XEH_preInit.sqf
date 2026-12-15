#include "..\script_component.hpp"

// the server keeps the deployed cases and their cables; clients send their actions as server events
if (isServer) then {
    // deployed cases, checked every CHECK_INTERVAL by acrex_relay_portable_fnc_checkCases
    GVAR(cases) = [];

    [ QGVAR(deploy),     { _this call FUNC(deployServer) } ]     call CBA_fnc_addEventHandler;
    [ QGVAR(pack),       { _this call FUNC(packServer) } ]       call CBA_fnc_addEventHandler;
    [ QGVAR(connect),    { _this call FUNC(connectServer) } ]    call CBA_fnc_addEventHandler;
    [ QGVAR(disconnect), { _this call FUNC(disconnectServer) } ] call CBA_fnc_addEventHandler;

    // ACRE2 connects a case radio itself after a mast change (sys_gsa fnc_handleMast); this handler runs right after
    // ACRE2's own one, before ACRE2's player-based check can drop the connection (acrex_relay_portable_fnc_adoptConnection)
    [ "acre_sys_gsa_connectGsa", { _this call FUNC(adoptConnection) } ] call CBA_fnc_addEventHandler;
};

// racks of a relay case: their states (which radio is mounted) go to the server at once (acrex_relay_portable_fnc_checkCases)
[ QGVAR(racksAdded), {
    params ["_racks"];
    { [_x] call acre_sys_data_fnc_addHighPriorityId } forEach _racks;
} ] call CBA_fnc_addEventHandler;

// messages from the server to the player who used a case action
[ QGVAR(notify), { [_this select 0] call CBA_fnc_notify } ] call CBA_fnc_addEventHandler;

// ACRE2's player cable to a ground spike that a relay case took over (acrex_relay_portable_fnc_checkCases): ACRE2
// lays it from a helper at the ground spike (sys_core fnc_handleConnectorRope); a player's own cable starts elsewhere
[ QGVAR(dropAcreCable), {
    params ["_gsa"];
    private _atGsa = (missionNamespace getVariable ["acre_sys_core_connectorRopeHelpers", []]) param [0, objNull];
    if (!isNull _atGsa && { !isNull _gsa } && { _atGsa distance _gsa < 1 }) then {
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
