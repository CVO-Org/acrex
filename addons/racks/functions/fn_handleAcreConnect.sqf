#include "..\script_component.hpp"

/*
* Author: Zorn
* Server handler of ACRE2's event acre_sys_gsa_connectGsa, right after ACRE2's own one: ACRE2 has connected a radio to a ground spike.
* - A mounted radio after a mast change: the rack goes on with the new ground spike (acrex_racks_fnc_followMast).
* - A mounted radio otherwise: acrex_racks_fnc_updateAntennas takes the connection over, or ends it.
* - A player's own radio, and a rack without a radio is connected to that ground spike: the rack keeps it. ACRE2's action isn't offered then
*   (CfgVehicles.hpp), but a menu can have been open already.
*
* Arguments:
* 0: Ground spike <OBJECT>
* 1: Radio ID <STRING>
* 2: Player <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_groundSpike, _radio, player] call acrex_racks_fnc_handleAcreConnect
*
* Public: No
*/

params [["_antenna", objNull, [objNull]], ["_radio", "", [""]], ["_player", objNull, [objNull]]];

if (!isServer || { isNull _antenna } || { _radio isEqualTo "" }) exitWith {};
_radio = toLower _radio;

private _object = (GVAR(racks) select { !isNull _x && { _radio in ([_x] call FUNC(getRadios)) } }) param [0, objNull];
if (!isNull _object) exitWith {
    private _place = _object getVariable [QGVAR(antennaPlace), []];
    private _isMast = _place isNotEqualTo [] && {
        _place params ["_class", "_pos", "", "_ended", "_others"];
        _ended >= 0 && { CBA_missionTime - _ended < MAST_CHANGE_TIME } && { !(_antenna in _others) } && { _antenna in ([[_class, _pos]] call FUNC(getMastPairs)) }
    };
    if (_isMast) then { [_object, _antenna] call FUNC(followMast) } else { [_object] call FUNC(updateAntennas) };
};

if !([_antenna] call FUNC(hasRacks)) exitWith {};
INFO_2("antenna %1 belongs to a rack, radio %2 disconnected again",_antenna,_radio);
[_radio] call FUNC(removeAcreCheck);
[_radio] call FUNC(detachAntenna);
[QGVAR(dropAcreCable), [_antenna]] call CBA_fnc_globalEvent;
[_antenna] call FUNC(updateMark);
if (!isNull _player) then { [QGVAR(notify), [LSTRING(antennaUsed)], _player] call CBA_fnc_targetEvent };
