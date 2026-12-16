#include "..\script_component.hpp"

/*
* Author: Zorn
* Server, every CHECK_INTERVAL: keeps the ground spike connections and cables of the Radio Station Racks right.
* - The radio left the housing (unmounted) or the housing was destroyed: disconnect the ground spike.
* - The housing and the ground spike are more than CONNECT_DISTANCE apart: disconnect (ACRE2's own check measures from
*   the player who mounted the radio, see acrex_racks_fnc_connectServer).
* - The ground spike is gone (destroyed, deleted, or picked up: ACRE2 disconnected it): disconnect, remove the cable.
* - The ground spike is marked for the radio, but the radio is not connected to it: give the ground spike free.
* - ACRE2 connected the radio to another ground spike object (mast mounted or taken off, sys_gsa fnc_handleMast):
*   take over the connection from ACRE2's check and cable, and lay the housing's cable again.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_racks_fnc_checkConnections
*
* Public: No
*/

{
    private _object = _x;

    // a mast change is going on, at most 1 s (acrex_racks_fnc_handleConnect)
    if (_object getVariable [QGVAR(mastChange), false]) then { continue };

    private _radio = _object getVariable [QGVAR(connectedRadio), ""];
    // a connection ACRE2 made for the housing's radio (mast change: disconnected and connected again, maybe between two checks)
    if (_radio isEqualTo "") then {
        private _mounted = [_object] call FUNC(getConnectRadio);
        private _ready = [_mounted] call FUNC(isRadioReady);
        if (_ready && { !isNull ([_object, _mounted] call FUNC(getGroundSpike)) }) then {
            _radio = _mounted;
            _object setVariable [QGVAR(connectedRadio), _radio, true];
        };
        // half a connection: the ground spike is marked, but the radio is not connected to it
        if (_radio isEqualTo "" && { _ready } && { ([_object, _mounted] call FUNC(getMarkedGroundSpikes)) isNotEqualTo [] }) then {
            INFO_2("%1: ground spike still marked for radio %2, given free",_object,_mounted);
            [_object] call FUNC(disconnectServer);
        };
    };
    if (_radio isEqualTo "") then { continue };

    private _gsa = [_object, _radio] call FUNC(getGroundSpike);

    if !(_radio in ([_object] call FUNC(getRadios))) then {
        [_object] call FUNC(disconnectServer);
        continue
    };

    if (isNull _gsa) then {
        // when ACRE2 ended it (picked up), this changes nothing but the cable; when not (destroyed, deleted, or the
        // radio's state was reset), the ground spike gets free and the radio gets its own antenna back
        INFO_2("%1: radio %2 lost its ground spike, disconnected",_object,_radio);
        [_object, true] call FUNC(disconnectServer);
        continue
    };

    if (_object distance _gsa > CONNECT_DISTANCE) then {
        INFO_4("%1 at %2 disconnected: ground spike at %3 is %4 m away",_object,getPosASL _object,getPosASL _gsa,_object distance _gsa);
        [_object] call FUNC(disconnectServer);
        continue
    };

    (_object getVariable [QGVAR(cable), []]) params ["", "", "", ["_cableGsa", objNull]];
    if (_cableGsa isNotEqualTo _gsa) then {
        [_gsa, _radio] call FUNC(adoptConnection);
        continue
    };

    // the housing has been moved: a cable doesn't move any more once its end is attached (acrex_racks_fnc_createCable).
    // Not while it is carried or dragged (ACE attaches it to the player), only once it has been put down
    if (isNull attachedTo _object && { getPosASL _object vectorDistance (_object getVariable [QGVAR(cableObjectPos), [0, 0, 0]]) > CABLE_MOVED }) then {
        [_object, _gsa] call FUNC(createCable);
    };
} forEach (GVAR(racks) select { !isNull _x });
