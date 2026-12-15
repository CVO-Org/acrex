#include "..\script_component.hpp"

/*
* Author: Zorn
* Server, every CHECK_INTERVAL: keeps the ground spike connections and cables of the deployed cases right.
* - The radio left the case (unmounted) or the case was destroyed: disconnect the ground spike.
* - The case and the ground spike are more than CONNECT_DISTANCE apart: disconnect (ACRE2's own check measures from
*   the player who mounted the radio, see acrex_relay_portable_fnc_connectServer).
* - The ground spike is gone (destroyed, or picked up: ACRE2 disconnected it): remove the cable.
* - ACRE2 connected the radio to another ground spike object (mast mounted or taken off, sys_gsa fnc_handleMast):
*   take over the connection from ACRE2's check and cable, and lay the case's cable again.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_relay_portable_fnc_checkCases
*
* Public: No
*/

GVAR(cases) = GVAR(cases) select { !isNull _x };

{
    private _case = _x;
    private _radio = _case getVariable [QGVAR(connectedRadio), ""];
    // a connection ACRE2 made for the case radio (mast change: disconnected and connected again, maybe between two checks)
    if (_radio isEqualTo "") then {
        private _mounted = ([_case] call FUNC(getCaseRadio)) param [0, ""];
        if (_mounted isNotEqualTo "" && { !isNull ([_case, _mounted] call FUNC(getCaseGroundSpike)) }) then {
            _radio = _mounted;
            _case setVariable [QGVAR(connectedRadio), _radio, true];
        };
    };
    if (_radio isEqualTo "") then { continue };

    private _gsa = [_case, _radio] call FUNC(getCaseGroundSpike);

    if (!alive _case || { !(_radio in ([_case] call FUNC(getCaseRadio))) }) then {
        [_case] call FUNC(disconnectServer);
        continue
    };

    if (isNull _gsa) then {
        _case setVariable [QGVAR(connectedRadio), "", true];
        [_case] call FUNC(removeCable);
        continue
    };

    if (_case distance _gsa > CONNECT_DISTANCE) then {
        [_case] call FUNC(disconnectServer);
        continue
    };

    if (((_case getVariable [QGVAR(cable), []]) param [3, objNull]) isNotEqualTo _gsa) then {
        [_gsa, _radio] call FUNC(adoptConnection);
    };
} forEach GVAR(cases);
