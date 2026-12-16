#include "..\script_component.hpp"

/*
* Author: Zorn
* What the check of the hardware of a Radio Station Rack finds, on this machine, without a calculation: for every slot the radio, whether
* it is on, its mode and its antenna. Without an external antenna there is a hint, that is no fault.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* [[fine <BOOL>, text <STRING>], ...] <ARRAY>
*
* Example:
* [_case] call acrex_relay_fnc_getHardwareFindings
*
* Public: No
*/

params ["_object"];

private _slots = _object getVariable [QEGVAR(racks,slots), []];
private _radios = [_object] call EFUNC(racks,getRadios);
private _antennas = [_object, true] call EFUNC(racks,getRelayRadios);
private _findings = [];
{
    private _radio = _x;
    if (count _slots > 1) then { _findings pushBack [true, format [localize ELSTRING(racks,slot), _forEachIndex + 1]] };
    if (_radio isEqualTo "") then { _findings pushBack [false, localize LSTRING(finding_noRadio)]; continue };

    _findings pushBack [true, format [localize LSTRING(finding_radio), getText (configFile >> "CfgWeapons" >> ([_radio] call acre_api_fnc_getBaseRadio) >> "displayName")]];
    private _on = [_radio] call FUNC(isRadioOn);
    _findings pushBack [_on, localize ([LSTRING(finding_radioOff), LSTRING(finding_radioOn)] select _on)];

    private _isRelay = ([_object, _forEachIndex] call EFUNC(racks,getMode)) isEqualTo "relay";
    private _mode = [LSTRING(finding_modeOperator), LSTRING(finding_modeRelay)] select _isRelay;
    if !([_radio] call EFUNC(racks,canRelay)) then { _mode = LSTRING(finding_modeOperatorOnly) };
    _findings pushBack [true, localize _mode];

    (_antennas param [_antennas findIf { (_x select 0) isEqualTo _radio }, []]) params ["", ["_antenna", ""], "", "", ["_external", objNull]];
    if (_antenna isEqualTo "") then { _findings pushBack [false, localize LSTRING(finding_noAntenna)]; continue };
    private _config = configFile >> "CfgAcreComponents" >> _antenna;
    _findings pushBack [true, format [localize ([LSTRING(finding_antenna), LSTRING(finding_internalAntenna)] select (isNull _external)), getText (_config >> "shortName"), getNumber (_config >> "height")]];
} forEach _radios;

if (_radios isEqualTo []) then { _findings pushBack [false, localize LSTRING(finding_noRadio)] };

_findings
