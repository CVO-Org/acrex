#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the class of a radio as in the list acrex_racks_radios.
*
* Arguments:
* 0: Radio ID or radio class <STRING>
*
* Return Value:
* Class, "" for a radio that fits no rack <STRING>
*
* Example:
* ["acre_prc152_id_1"] call acrex_racks_fnc_getRadioClass
*
* Public: No
*/

params ["_radio"];

private _class = toLower _radio;
private _id = _class find "_id_";
if (_id != -1) then { _class = _class select [0, _id] };

private _config = configFile >> QGVAR(radios) >> _class;
if !(isClass _config) exitWith { "" };

configName _config
