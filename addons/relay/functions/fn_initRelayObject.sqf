#include "..\script_component.hpp"

/*
* Author: Zorn
* Init of the relay objects (CfgVehicles with acrex_relay_isRelay = 1): makes them relays with the values of
* their config and adds their radio racks. Runs on the server, also for objects placed by Zeus.
* Waits one frame, so the 3DEN attributes (acrex_relay_active, acrex_relay_preset) are set. They are start values, on
* the server only: scripts ask acrex_relay_fnc_isRelayActive.
*
* Config entries of the object class:
*   acrex_relay_antenna        - ACRE2 antenna class <STRING>
*   acrex_relay_antennaHeight  - antenna height above the object's position, in metres <NUMBER>
*   acrex_relay_power          - transmit power in mW until a rack radio exists <NUMBER>
*   acrex_relay_powerFactor    - multiplies the rack radio's power <NUMBER>
*   acrex_relay_racks[]        - {{rack class, radio class}, ...} <ARRAY>
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_relayObject] call acrex_relay_fnc_initRelayObject
*
* Public: No
*/

params ["_object"];

if (!isServer || { is3DEN }) exitWith {};

[{
    params ["_object"];
    if (isNull _object) exitWith {};

    private _config = configOf _object;
    [_object, [
        ["antenna",     getText   (_config >> QGVAR(antenna))],
        ["height",      getNumber (_config >> QGVAR(antennaHeight))],
        ["power",       getNumber (_config >> QGVAR(power))],
        ["powerFactor", getNumber (_config >> QGVAR(powerFactor))],
        ["mode",        _object getVariable [QGVAR(mode), MODE_SIMPLE]],
        ["name",        _object getVariable [QGVAR(name), ""]],
        ["active",      _object getVariable [QGVAR(active), true]]
    ]] call FUNC(addRelay);

    private _racks = [_object] call FUNC(getRelayRacks);
    if (_racks isNotEqualTo []) then {
        [_object, _racks] call FUNC(addRelayRacks);
    };
}, [_object]] call CBA_fnc_execNextFrame;
