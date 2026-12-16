#include "..\script_component.hpp"

/*
* Author: Zorn
* Adds the racks an object doesn't have yet, and looks again after RACK_CHECK_TIME whether they are there. Server only.
*
* ACRE2 lets one player's machine add a rack and tells nobody when that fails, e.g. because the player left at that
* moment. A missing rack is added again, up to RACK_TRIES times. A rack whose radio never got its ID stays empty: ACRE2
* refuses to mount another one in a rack with a fixed radio (acre_api_fnc_mountRackRadio), so that is only logged
* (acrex_relay_checkRackRadios - only machines with a player know the radios).
*
* Arguments:
* 0: Object with initialised racks (acrex_racks_fnc_initRacks) <OBJECT>
* 1: Rack configurations, see acre_api_fnc_addRackToVehicle <ARRAY>
* 2: Try <NUMBER> (default: 1)
*
* Return Value:
* None
*
* Example:
* [_terminal, [["ACRE_VRC103", "Relay 1", "Relay", false, ["external"], [], "ACRE_PRC117F", [], []]]] call acrex_relay_fnc_fillRacks
*
* Public: No
*/

params ["_object", "_configurations", ["_try", 1]];

if (!isServer || { isNull _object }) exitWith {};

// the configurations without a rack of their class on the object
private _present = ([_object] call acre_api_fnc_getVehicleRacks) apply { [_x] call acre_sys_rack_fnc_getRackBaseClassname };
private _missing = _configurations select {
    private _class = _x select 0;
    private _index = _present findIf { _x == _class };
    if (_index != -1) then { _present deleteAt _index };
    _index == -1
};

// what is left of the same classes is one too many
private _extra = _present select { private _class = _x; _configurations findIf { (_x select 0) == _class } != -1 };
if (_extra isNotEqualTo []) then { ERROR_2("%1: more ACRE2 racks than wanted: %2",_object,_extra); };

if (_missing isEqualTo []) exitWith {
    private _players = (([] call CBA_fnc_players) select RACKS_READY);
    private _radios = { !(_x select 3) && { (_x select 6) isNotEqualTo "" } } count _configurations;
    if (_players isEqualTo [] || { _radios == 0 }) exitWith {};
    [QGVAR(checkRackRadios), [_object, _radios], _players select 0] call CBA_fnc_targetEvent;
};

if (_try > RACK_TRIES) exitWith {
    ERROR_3("%1: %2 of %3 ACRE2 racks still missing, giving up",_object,count _missing,count _configurations);
};
if (_try > 1) then { WARNING_3("%1: %2 ACRE2 racks missing, try %3",_object,count _missing,_try); };

{ [_object, _x, false, RACKS_READY] call acre_api_fnc_addRackToVehicle } forEach _missing;

// the starting channels as soon as the radios are there; should that player leave, the check at the end does it
private _ready = (([] call CBA_fnc_players) select RACKS_READY);
if (_ready isNotEqualTo []) then { [QGVAR(setRackChannels), [_object], _ready select 0] call CBA_fnc_targetEvent };

[{
    params ["_object", "_configurations", "_try"];
    // waits for a player again, should all have left
    [_object, { _this call FUNC(fillRacks) }, [_object, _configurations, _try + 1]] call EFUNC(racks,initRacks);
}, [_object, _configurations, _try], RACK_CHECK_TIME] call CBA_fnc_waitAndExecute;
