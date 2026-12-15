#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets the relay signal function as ACRE2's custom signal function.
* ACRE2 has one slot for it: a function set before (by a mission or another mod) is kept and used for the direct path.
* Called on every client at mission start. Call it again if a mission replaced the custom signal function.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call acrex_relay_fnc_registerSignalFunc
*
* Public: Yes
*/

if !(hasInterface) exitWith {};

// a plain wrapper, not the compiled function itself: ACRE2 stores the code in a variable,
// and final code (CfgFunctions) would make that variable final - nobody could change or clear it afterwards
if ( isNil QGVAR(signalFuncWrapper) ) then {
    GVAR(signalFuncWrapper) = { _this call FUNC(getSignal) };
};

// ACRE2's own direct path; getSignal compares with it to know whether the direct signal comes from ACRE2
if ( isNil QGVAR(acreSignalFunc) ) then {
    GVAR(acreSignalFunc) = { _this call acre_sys_signal_fnc_getSignalCore };
};

private _existing = missionNamespace getVariable "acre_sys_signal_customSignalFunc";

if ( isNil "_existing" ) then {
    GVAR(directSignalFunc) = GVAR(acreSignalFunc);
} else {
    // registered again while ours is still set: keep the direct path as it is (it may be another mod's function)
    if ( _existing isEqualTo GVAR(signalFuncWrapper) ) exitWith {
        if ( isNil QGVAR(directSignalFunc) ) then {
            GVAR(directSignalFunc) = GVAR(acreSignalFunc);
        };
    };

    WARNING("ACRE2 custom signal function was already set - relays use it for the direct path");
    GVAR(directSignalFunc) = _existing;
};

[ GVAR(signalFuncWrapper) ] call acre_api_fnc_setCustomSignalFunc;
