#include "..\script_component.hpp"

/*
* Author: Zorn
* Server, every CHECK_INTERVAL: keeps the ground spike connections and cables of the deployed cases right.
* - The radio left the case (unmounted) or the case was destroyed: disconnect the ground spike.
* - The case and the ground spike are more than CONNECT_DISTANCE apart: disconnect (ACRE2's own check measures from
*   the player who mounted the radio, see acrex_relay_portable_fnc_connectServer).
* - The ground spike is gone (destroyed, deleted, or picked up: ACRE2 disconnected it): disconnect, remove the cable.
* - The ground spike is marked for the radio, but the radio is not connected to it: give the ground spike free.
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

    // ACRE2 clients hold a rack's state back for up to 5 s before they send it. Until then the server does not know a
    // radio was just mounted: connecting fails, and packing would delete the case with the radio in it. Every client
    // (also one that joins later) sends the states of the case racks at once (event racksAdded, XEH_preInit)
    private _racks = [_case] call acre_sys_rack_fnc_getVehicleRacks;
    if (_racks isNotEqualTo (_case getVariable [QGVAR(announcedRacks), []])) then {
        _case setVariable [QGVAR(announcedRacks), +_racks];
        private _jipId = format [QGVAR(racks_%1), netId _case];
        [ QGVAR(racksAdded), [+_racks], _jipId ] call CBA_fnc_globalEventJIP;
        [_jipId, _case] call CBA_fnc_removeGlobalEventJIP;
    };

    [_case] call FUNC(updateCase);

    // a mast change is going on, at most 1 s (acrex_relay_portable_fnc_handleConnect)
    if (_case getVariable [QGVAR(mastChange), false]) then { continue };

    private _radio = _case getVariable [QGVAR(connectedRadio), ""];
    // a connection ACRE2 made for the case radio (mast change: disconnected and connected again, maybe between two checks)
    if (_radio isEqualTo "") then {
        private _mounted = ([_case] call FUNC(getCaseRadio)) param [0, ""];
        private _ready = [_mounted] call FUNC(isRadioReady);
        if (_ready && { !isNull ([_case, _mounted] call FUNC(getCaseGroundSpike)) }) then {
            _radio = _mounted;
            _case setVariable [QGVAR(connectedRadio), _radio, true];
        };
        // half a connection: the ground spike is marked, but the radio is not connected to it
        if (_radio isEqualTo "" && { _ready } && { ([_case, _mounted] call FUNC(getMarkedGroundSpikes)) isNotEqualTo [] }) then {
            INFO_2("relay case %1: ground spike still marked for radio %2, given free",_case,_mounted);
            [_case] call FUNC(disconnectServer);
        };
    };
    if (_radio isEqualTo "") then { continue };

    private _gsa = [_case, _radio] call FUNC(getCaseGroundSpike);

    if (!alive _case || { !(_radio in ([_case] call FUNC(getCaseRadio))) }) then {
        [_case] call FUNC(disconnectServer);
        continue
    };

    if (isNull _gsa) then {
        // when ACRE2 ended it (picked up), this changes nothing but the cable; when not (destroyed, deleted, or the
        // radio's state was reset), the ground spike gets free and the radio gets its own antenna back
        INFO_2("relay case %1: radio %2 lost its ground spike, disconnected",_case,_radio);
        [_case, true] call FUNC(disconnectServer);
        continue
    };

    if (_case distance _gsa > CONNECT_DISTANCE) then {
        INFO_4("relay case %1 at %2 disconnected: ground spike at %3 is %4 m away",_case,getPosASL _case,getPosASL _gsa,_case distance _gsa);
        [_case] call FUNC(disconnectServer);
        continue
    };

    (_case getVariable [QGVAR(cable), []]) params ["", "", "", ["_cableGsa", objNull]];
    if (_cableGsa isNotEqualTo _gsa) then {
        [_gsa, _radio] call FUNC(adoptConnection);
        continue
    };

    // the case has been moved: a cable doesn't move any more once its end is attached (acrex_relay_portable_fnc_createCable).
    // Not while it is carried or dragged (ACE attaches it to the player), only once it has been put down
    if (isNull attachedTo _case && { getPosASL _case vectorDistance (_case getVariable [QGVAR(cableCasePos), [0, 0, 0]]) > CABLE_MOVED }) then {
        [_case, _gsa] call FUNC(createCable);
    };
} forEach GVAR(cases);
