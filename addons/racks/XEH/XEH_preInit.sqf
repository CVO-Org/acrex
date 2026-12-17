#include "..\script_component.hpp"

#include "initSettings.inc.sqf"

// the server keeps the racks and changes them; clients send their requests as server events
if (isServer) then {
    GVAR(racks) = [];       // all Radio Station Racks
    GVAR(jobs) = [];        // radios being mounted or taken out (acrex_racks_fnc_runJobs)
    GVAR(handovers) = [];   // radios on their way to a player (acrex_racks_fnc_runHandovers)
    GVAR(nextJob) = 0;
    GVAR(antennaWaits) = createHashMap;     // radio ID -> since when it waits for the external antenna (acrex_racks_fnc_updateAntennas)
    GVAR(nextNumber) = 1;   // of the next rack without a name (acrex_racks_fnc_setName)

    [QGVAR(mountRadio),    { _this call FUNC(mountRadioServer) }] call CBA_fnc_addEventHandler;
    [QGVAR(takeRadio),     { _this call FUNC(takeRadioServer) }]  call CBA_fnc_addEventHandler;
    [QGVAR(radioReleased), { _this call FUNC(radioReleased) }]    call CBA_fnc_addEventHandler;
    [QGVAR(radioGiven),    { _this call FUNC(radioGiven) }]       call CBA_fnc_addEventHandler;
    [QGVAR(switchMode),    { _this call FUNC(switchModeServer) }] call CBA_fnc_addEventHandler;
    [QGVAR(setMode),       { _this call FUNC(setMode) }]          call CBA_fnc_addEventHandler;
    [QGVAR(rename),        { _this call FUNC(renameServer) }]     call CBA_fnc_addEventHandler;
    [QGVAR(setName),       { _this call FUNC(setName) }]          call CBA_fnc_addEventHandler;
    [QGVAR(connect),       { _this call FUNC(connectServer) }]    call CBA_fnc_addEventHandler;
    [QGVAR(disconnect),    { _this call FUNC(disconnectServer) }] call CBA_fnc_addEventHandler;

    // a player has joined (XEH_postInit): the cables once for all who join shortly after each other, e.g. at mission start
    GVAR(joins) = []; // [time of the first one, time of the last one], [] while nobody waits
    [QGVAR(joined), {
        if (GVAR(joins) isNotEqualTo []) exitWith { GVAR(joins) set [1, CBA_missionTime] };
        GVAR(joins) = [CBA_missionTime, CBA_missionTime];
        [{
            GVAR(joins) params ["_first", "_last"];
            CBA_missionTime - _last >= JOIN_DELAY || { CBA_missionTime - _first >= JOIN_DELAY_MAX }
        }, {
            GVAR(joins) = [];
            [] call FUNC(renewCables);
        }] call CBA_fnc_waitUntilAndExecute;
    }] call CBA_fnc_addEventHandler;

    // an antenna that was not there yet when a rack wanted to connect at mission start (acrex_racks_fnc_fillRack)
    [QGVAR(antennaAdded), {
        params ["_antenna"];
        {
            if (_antenna in ([_x] call FUNC(findAntennas)) && { [_x, _antenna] call FUNC(connectServer) }) then { _x setVariable [QGVAR(connectLater), nil] };
        } forEach (GVAR(racks) select { _x getVariable [QGVAR(connectLater), false] && { isNull ([_x] call FUNC(getExternalAntenna)) } });
    }] call CBA_fnc_addEventHandler;

    // ACRE2 has connected a radio to a ground spike; this handler runs right after ACRE2's own one
    ["acre_sys_gsa_connectGsa", { _this call FUNC(handleAcreConnect) }] call CBA_fnc_addEventHandler;
    // or disconnected one: a player at the ground spike, before picking it up, or before a mast change. Which one it was shows a moment
    // later (acrex_racks_fnc_checkConnections)
    ["acre_sys_gsa_disconnectGsa", {
        params ["_antenna"];
        {
            private _place = _x getVariable [QGVAR(antennaPlace), []];
            if (_place isNotEqualTo []) then { _place set [3, CBA_missionTime] };
        } forEach ((_antenna getVariable [QGVAR(connectedRacks), []]) select { !isNull _x });
    }] call CBA_fnc_addEventHandler;
};

// changes of these ACRE2 racks go out at once (acrex_racks_fnc_announceRacks)
[QGVAR(racksChanged), {
    params ["_racks"];
    { [_x] call acre_sys_data_fnc_addHighPriorityId } forEach _racks;
}] call CBA_fnc_addEventHandler;
// in Relay Mode nobody uses the radio any more; ACRE2 would only notice up to a second later
[QGVAR(modeChanged), {
    params ["_object", "_slot"];
    if (([_object, _slot] call FUNC(getMode)) isNotEqualTo MODE_RELAY) exitWith {};
    private _radio = ([_object] call FUNC(getRadios)) param [_slot, ""];
    if (_radio isNotEqualTo "") then { [_object, _radio] call FUNC(endUse) };
}] call CBA_fnc_addEventHandler;
// a radio leaves its rack (acrex_racks_fnc_emptyRack)
[QGVAR(endUse), { _this call FUNC(endUse) }] call CBA_fnc_addEventHandler;
[QGVAR(rackRemoved), {
    params ["_rack"];
    [_rack] call acre_sys_data_fnc_removeHighPriorityId;
}] call CBA_fnc_addEventHandler;
// ACRE2 has given a new rack its ID. This runs before ACRE2's own handler (from its postInit) sets the rack up, so that the
// server knows that at once too
["acre_sys_rack_returnRackId", {
    params ["_object", "_rack"];
    if ([_object] call FUNC(isRack)) then { [_rack] call acre_sys_data_fnc_addHighPriorityId };
}] call CBA_fnc_addEventHandler;

// [ground spike] ACRE2's player cable of this machine starts from (sys_core fnc_handleConnectorRope, type 1), [] without
GVAR(acreCableGroundSpike) = [];
["acre_sys_core_handleConnectorRopeEvent", {
    params ["_state", ["_type", 0], ["_from", objNull]];
    GVAR(acreCableGroundSpike) = [[], [_from]] select (_state && { _type == 1 });
}] call CBA_fnc_addEventHandler;

// ACRE2's player cable to a ground spike that a housing took over (acrex_racks_fnc_updateAntennas); a
// cable from another ground spike stays. The ground spike can already be deleted here (null), then the cable goes too
[QGVAR(dropAcreCable), {
    params ["_gsa"];
    if (GVAR(acreCableGroundSpike) isEqualTo [_gsa]) then {
        ["acre_sys_core_handleConnectorRopeEvent", [false]] call CBA_fnc_localEvent;
    };
}] call CBA_fnc_addEventHandler;

// the built-in speakers: radio ID -> [object, volume] for those that play now (acrex_racks_fnc_playSpeakers)
GVAR(speakerRadios) = createHashMap;
// they need a list ACRE2 keeps for itself. Without it there are no speakers, and the menu and Zeus don't offer any
GVAR(hasSpeakers) = !isNil "acre_sys_data_radioEventCache" && { acre_sys_data_radioEventCache isEqualType locationNull };
if (!GVAR(hasSpeakers)) then { WARNING("this version of ACRE2 has no acre_sys_data_radioEventCache as acrex knows it: the built-in speakers of the racks are switched off") };
[QGVAR(playSpeakers), { _this call FUNC(playSpeakers) }] call CBA_fnc_addEventHandler;
if (isServer) then {
    { [_x, { [_this select 0] call FUNC(updateSpeakers) }] call CBA_fnc_addEventHandler } forEach [QGVAR(slotChanged), QGVAR(modeChanged)];
    [QGVAR(setSpeaker), { _this call FUNC(setSpeaker) }] call CBA_fnc_addEventHandler;
    [QGVAR(speakerRequest), { _this call FUNC(setSpeakerServer) }] call CBA_fnc_addEventHandler;
};

// Zeus: lines of other addons in the window (acrex_racks_fnc_addEditLine), key -> [get, set]
GVAR(editLines) = createHashMap;
[QGVAR(editMessage), { _this call FUNC(showEditMessage) }] call CBA_fnc_addEventHandler;
if (isServer) then { [QGVAR(edit), { _this call FUNC(editServer) }] call CBA_fnc_addEventHandler };

// the radios a housing shows in its slots (acrex_racks_fnc_updateLook)
[QGVAR(showRadios), { _this call FUNC(showRadios) }] call CBA_fnc_addEventHandler;
if (isServer) then { [QGVAR(slotChanged), { [_this select 0] call FUNC(updateLook) }] call CBA_fnc_addEventHandler };

// from the server to one player's machine
[QGVAR(releaseRadio), { _this call FUNC(releaseRadio) }] call CBA_fnc_addEventHandler;
[QGVAR(giveRadio),    { _this call FUNC(giveRadio) }]    call CBA_fnc_addEventHandler;
[QGVAR(setChannel),   { _this call FUNC(setChannel) }]   call CBA_fnc_addEventHandler;
// the server sends the key, so that every player reads the message in their own language
[QGVAR(notify), { [localize (_this select 0)] call CBA_fnc_notify }] call CBA_fnc_addEventHandler;

// housings have their own action (acrex_racks_fnc_rackActions). ACRE2 adds its action "Racks" once per class (sys_rack
// fnc_initActionVehicle) and leaves out the classes in this list
if (hasInterface) then {
    {
        acre_sys_rack_initializedVehicleClasses pushBackUnique configName _x;
    } forEach (QUOTE(getNumber (_x >> QQGVAR(slots)) > 0) configClasses (configFile >> "CfgVehicles"));
};
