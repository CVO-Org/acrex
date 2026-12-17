#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the radios of a Radio Station Rack that relay: mounted and in Relay Mode, each with the one antenna it relays over. This is
* all the addon relay asks a rack. Whether a radio is switched on is up to the relay. The same on every machine.
*
* The antenna is the external one when the radio has one, else the internal one. A rack with ACRE2's vehicle antenna (acrex_racks_antenna
* "rack") has both: then the external one, unless its tip is more than ANTENNA_TIP_MARGIN below the other. When a player talks
* over the radio, ACRE2 calculates both and takes the better one; for a relay that would double the requests.
*
* Not over ACRE2's antenna search (sys_components fnc_findAntenna), which looks through all racks of the mission each time. The tip of
* an internal antenna is where that one puts it.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Every mounted radio, whatever its mode: for the relay's checks <BOOL> (default: false)
*
* Return Value:
* [[radio ID, ACRE2 antenna, position ASL of its tip, direction, external antenna or objNull], ...] <ARRAY>
*
* Example:
* [_box] call acrex_racks_fnc_getRelayRadios
*
* Public: No
*/

params [["_object", objNull, [objNull]], ["_all", false, [false]]];

private _components = configFile >> "CfgAcreComponents";
private _found = [];
{
    _x params ["_radio", "_rack", "_state"];
    if (_state != STATE_MOUNTED || { !_all && { ([_object, _forEachIndex] call FUNC(getMode)) isNotEqualTo MODE_RELAY } }) then { continue };

    private _internal = [[_radio] call FUNC(getOwnAntenna)];
    if ((_object getVariable [QGVAR(antenna), ANTENNA_RADIO]) isEqualTo ANTENNA_RACK) then {
        private _connected = [_rack] call acre_sys_components_fnc_getAllConnectedComponents;
        if (!isNil "_connected") then { _internal append (_connected apply { (_x select 1) select 0 }) };
    };
    // the highest one
    private _best = ["", -1];
    {
        private _config = _components >> _x;
        if (getNumber (_config >> "type") != ACRE_COMPONENT_ANTENNA) then { continue };
        private _height = getNumber (_config >> "height");
        if (_height > (_best select 1)) then { _best = [_x, _height] };
    } forEach (_internal - [""]);
    _best params ["_antenna", "_height"];

    private _tip = getPosASL _object;
    if !(_object isKindOf "House") then { _tip = _tip vectorAdd [0, 0, (boundingCenter _object) select 2] };
    _tip = _tip vectorAdd (vectorUp _object vectorMultiply (_height max 0));
    private _dir = vectorDir _object;

    private _external = [_radio] call FUNC(getRadioAntenna);
    if (alive _external) then {
        private _component = getText (configFile >> QGVAR(antennas) >> typeOf _external >> "component");
        // as ACRE2 asks for it (sys_components fnc_findAntenna)
        private _base = getText (configOf _external >> "acre_antennaPosFnc");
        _base = if (_base isEqualTo "") then { getPosASL _external } else { [_external, 0] call (missionNamespace getVariable [_base, { getPosASL (_this select 0) }]) };
        private _externalTip = _base vectorAdd (vectorUp _external vectorMultiply getNumber (_components >> _component >> "height"));
        if (_antenna isNotEqualTo "" && { count _internal > 1 && { (_tip select 2) - (_externalTip select 2) > ANTENNA_TIP_MARGIN } }) exitWith { _external = objNull };
        _antenna = _component;
        _tip = _externalTip;
        _dir = vectorDir _external;
    } else {
        _external = objNull;
    };
    if (_antenna isEqualTo "") then { continue };

    _found pushBack [_radio, _antenna, _tip, _dir, _external];
} forEach (_object getVariable [QGVAR(slots), []]);

_found
