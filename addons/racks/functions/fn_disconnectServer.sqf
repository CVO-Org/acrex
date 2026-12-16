#include "..\script_component.hpp"

/*
* Author: Zorn
* Disconnects the radio of a Radio Station Rack from its ground spike, on the server, and removes the cable.
* Does what ACRE2's own disconnection does (sys_gsa fnc_disconnectServer, ACRE2 2.14): the radio gets its own antenna
* back and the ground spike is free. Without ACRE2's message and cable removal for the radio's "object", which for a
* radio a player mounted is still that player: it would take away that player's own ground spike cable.
* Also repairs a connection that is only half there (the housing is not connected, but the ground spike is still marked,
* or a client still takes the radio for connected): afterwards everything is free on every machine.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Still remember the ground spike, for a mast change that may be going on <BOOL> (default: false)
*
* Return Value:
* None
*
* Example:
* [_object] call acrex_racks_fnc_disconnectServer
*
* Public: No
*/

params [["_object", objNull, [objNull]], ["_remember", false, [false]]];

if (!isServer || { isNull _object }) exitWith {};

if (!_remember) then { _object setVariable [QGVAR(groundSpike), nil] };

private _radio = _object getVariable [QGVAR(connectedRadio), ""];
// not connected as far as the housing knows: clean up for the radio in it
if (_radio isEqualTo "") then {
    private _mounted = [_object] call FUNC(getConnectRadio);
    if ([_mounted] call FUNC(isRadioReady)) then { _radio = _mounted };
};
if (_radio isNotEqualTo "") then {
    private _gsa = [_object, _radio] call FUNC(getGroundSpike);
    if (!isNull _gsa && { (_gsa getVariable ["acre_sys_gsa_connectedRadio", ""]) == _radio }) then {
        _gsa setVariable ["acre_sys_gsa_connectedRadio", "", true];
    };
    { _x setVariable ["acre_sys_gsa_connectedRadio", "", true] } forEach ([_object, _radio] call FUNC(getMarkedGroundSpikes));

    // nil for a radio ACRE2 no longer knows (deleted with its rack): nothing to give back
    private _state = [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent;
    if (!isNil "_state") then {
        // the radio's own antenna again (its default antenna component on connector 0)
        private _baseClass = [_radio] call acre_api_fnc_getBaseRadio;
        {
            _x params ["", "_component"];
            if (getNumber (configFile >> "CfgAcreComponents" >> _component >> "type") == ACRE_COMPONENT_ANTENNA) exitWith {
                [_radio, 0, _component, call acre_main_fnc_fastHashCreate, true] call acre_sys_components_fnc_attachSimpleComponent;
            };
        } forEach getArray (configFile >> "CfgAcreComponents" >> _baseClass >> "defaultComponents");
        [_radio, "setState", ["externalAntennaConnected", [false, objNull]]] call acre_sys_data_fnc_dataEvent;
    };

    [_radio] call FUNC(removeAcreCheck);
    _object setVariable [QGVAR(connectedRadio), "", true];
};

[_object] call FUNC(removeCable);
