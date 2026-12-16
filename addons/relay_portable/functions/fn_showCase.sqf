#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows the radio in the slot of a relay case and its lid, on this machine. A case for one kind of radio always has this
* radio's mount, the universal one has none while it is empty.
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Radio as in acrex_housings_radios, "" for none <STRING>
* 2: Lid open <BOOL>
*
* Return Value:
* None
*
* Example:
* [_case, "prc152", true] call acrex_relay_portable_fnc_showCase
*
* Public: No
*/

params [["_case", objNull, [objNull]], ["_radio", "", [""]], ["_open", false, [false]]];

if (isNull _case) exitWith {};

// opening the lid doesn't make the radio's model anew
if (_radio isNotEqualTo (_case getVariable [QGVAR(shownRadio), "-"])) then {
    _case setVariable [QGVAR(shownRadio), _radio];
    [_case, 1, _radio] call EFUNC(housings,setRadio);

    private _class = getText (configOf _case >> QGVAR(radioClass));
    if (_radio isEqualTo "" && { _class isNotEqualTo "" }) then {
        private _mount = ((CASE_RACKS select { (_x select 1) == _class }) param [0, ["", "", "empty"]]) select 2;
        [_case, "mount_1_empty", 1] call EFUNC(housings,animatePart);
        [_case, "mount_1_" + _mount, 0] call EFUNC(housings,animatePart);
    };
};

_case animateSource ["lid", parseNumber _open];
