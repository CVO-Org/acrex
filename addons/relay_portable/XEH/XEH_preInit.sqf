#include "..\script_component.hpp"

// clients send their actions as server events; the radio, the ground spike and the cable are in the addon racks
if (isServer) then {
    [ QGVAR(deploy), { _this call FUNC(deployServer) } ] call CBA_fnc_addEventHandler;
    [ QGVAR(pack),   { _this call FUNC(packServer) } ]   call CBA_fnc_addEventHandler;
    [ QGVAR(setLid), { _this call FUNC(setLidServer) } ] call CBA_fnc_addEventHandler;
    [ QEGVAR(racks,slotChanged), {
        params ["_case"];
        if (getNumber (configOf _case >> QGVAR(isCase)) == 1) then { [_case] call FUNC(updateCase) };
    } ] call CBA_fnc_addEventHandler;
};

// the radio in the slot and the lid (acrex_relay_portable_fnc_updateCase)
[ QGVAR(showCase), { _this call FUNC(showCase) } ] call CBA_fnc_addEventHandler;

// the packed-up case item for the player who packed it; to the ground at their feet when it does not fit
[ QGVAR(giveItem), {
    params ["_unit", "_item"];
    if (_unit canAdd _item) exitWith { _unit addItem _item; };
    private _holder = createVehicle ["GroundWeaponHolder", getPosATL _unit, [], 0, "CAN_COLLIDE"];
    _holder addItemCargoGlobal [_item, 1];
    [localize LSTRING(itemOnGround)] call CBA_fnc_notify;
} ] call CBA_fnc_addEventHandler;
