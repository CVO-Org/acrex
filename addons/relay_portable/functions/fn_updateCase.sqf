#include "..\script_component.hpp"

/*
* Author: Zorn
* Keeps the racks and the look of a relay case in step with its lid and its radio. Server only, called when the lid moves
* and every CHECK_INTERVAL.
*
* A rack can be reached while its ACRE2 state "allowed" holds "external". With the lid closed no rack has it, and with a
* radio in the case only the radio's rack: so there's one radio at a time, and nobody reaches it through a closed lid.
* ACRE2 has no function for this, the state is its own. A player who uses the radio loses it about a second after the lid
* closes (sys_rack fnc_rackPFH). The relay doesn't ask for this state: it goes on with the lid closed.
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_portable_fnc_updateCase
*
* Public: No
*/

params ["_case"];

if (!isServer || { isNull _case }) exitWith {};

private _open = _case getVariable [QGVAR(lidOpen), false];
private _racks = [_case] call acre_sys_rack_fnc_getVehicleRacks;
private _full = _racks select { ([_x] call acre_sys_rack_fnc_getMountedRadio) isNotEqualTo "" };

// the rack in use: the one with the connected radio, else the one that was in use before
private _connected = _case getVariable [QGVAR(connectedRadio), ""];
private _index = _full findIf { _connected isNotEqualTo "" && { ([_x] call acre_sys_rack_fnc_getMountedRadio) == _connected } };
if (_index == -1) then { _index = _full find (_case getVariable [QGVAR(usedRack), ""]) };
private _used = _full param [_index max 0, ""];
_case setVariable [QGVAR(usedRack), _used];

// two players were faster than the server: what came second is laid down next to the case
{
    private _radio = [_x] call acre_sys_rack_fnc_getMountedRadio;
    if !("_id_" in toLower _radio) then { continue };
    INFO_3("relay case %1: second radio %2 taken out of rack %3",_case,_radio,_x);
    // as ACRE2 sys_rack fnc_unmountRadio, without a player
    [_x, "setState", ["mountedRadio", ""]] call acre_sys_data_fnc_dataEvent;
    [_x, _radio] call acre_sys_components_fnc_detachAllConnectorsFromComponent;
    [_x, "unmountRadio", _radio] call acre_sys_data_fnc_dataEvent;
    private _pos = _case modelToWorldWorld [0, -0.6, 0];
    _pos set [2, (getPosASL _case) select 2];
    private _holder = createVehicle ["GroundWeaponHolder", ASLToATL _pos, [], 0, "CAN_COLLIDE"];
    _holder addItemCargoGlobal [_radio, 1];
} forEach (_full - [_used]);

{
    private _wanted = [[], ["external"]] select (_open && { _used isEqualTo "" || { _x isEqualTo _used } });
    private _allowed = [_x, "getState", "allowed"] call acre_sys_data_fnc_dataEvent;
    // nil: ACRE2 hasn't set the rack up yet
    if (!isNil "_allowed" && { _allowed isNotEqualTo _wanted }) then {
        [_x, "setState", ["allowed", _wanted]] call acre_sys_data_fnc_dataEvent;
    };
} forEach _racks;

// the mount and the radio in the slot, on every machine, also for players who join later
private _radio = "";
if (_used isNotEqualTo "") then {
    private _rackClass = [_used] call acre_sys_rack_fnc_getRackBaseClassname;
    _radio = ((CASE_RACKS select { (_x select 0) == _rackClass }) param [0, ["", "", ""]]) select 2;
};
private _look = [_radio, _open];
if (_look isNotEqualTo (_case getVariable [QGVAR(look), []])) then {
    private _jipId = format [QGVAR(look_%1), netId _case];
    private _first = isNil { _case getVariable QGVAR(look) };
    _case setVariable [QGVAR(look), _look];
    [ QGVAR(showCase), [_case, _radio, _open], _jipId ] call CBA_fnc_globalEventJIP;
    if (_first) then { [_jipId, _case] call CBA_fnc_removeGlobalEventJIP };
};
