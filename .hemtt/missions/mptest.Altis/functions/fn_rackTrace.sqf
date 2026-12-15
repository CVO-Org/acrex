/*
* Author: Zorn
* Logs the way of the ACRE2 rack setup on this machine (id R09, lines "rack trace | ..."), to see where it stops when
* racks don't appear. Called in preInit, so it listens before ACRE2 does (ACRE2 adds its handlers in postInit).
*   server: the player appears (is the unit still local to the server, is its machine ready for racks?), ACRE2 picked a player for an object (the init
*           event goes out in the same moment), rack events that ran on the server
*   client: the network message arrived, the event ran and whether ACRE2 listened already
*   both:   "initialized" and the racks of an object, as they change on this machine
* Only logs, changes nothing.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_rackTrace;
*
* Public: No
*/

mptest_fnc_rackTraceLog = {
    ["R09", "INFO", format ["rack trace | frame %1, mission time %2 s: %3", diag_frameNo, CBA_missionTime toFixed 3, _this]] call mptest_fnc_log;
};

// how many handlers besides the one of this trace: 0 means ACRE2 doesn't listen (yet)
mptest_fnc_rackTraceHandlers = { (count (CBA_events_eventNamespace getVariable [_this, []]) - 1) max 0 };

mptest_rackTraceEvents = ["acre_sys_rack_initVehicleRacks", "acre_sys_rack_addVehicleRacks", "acre_sys_rack_returnRackId", "acre_sys_rack_returnRadioId"];
{
    [_x, {
        (format ["event %1 ran here, other handlers: %2, arguments %3", _thisArgs, _thisArgs call mptest_fnc_rackTraceHandlers, _this]) call mptest_fnc_rackTraceLog;
    }, _x] call CBA_fnc_addEventHandlerArgs;
} forEach mptest_rackTraceEvents;

// the network message of CBA's events, also when nobody listens to the event itself. Not possible before the mission
// starts (CBA adds its own handler the same way)
if ( !isServer ) then {
    0 spawn {
        (format ["network handler added, message before that: %1", if ( isNil "CBAs" ) then { "none" } else { CBAs select 0 }]) call mptest_fnc_rackTraceLog;
        "CBAs" addPublicVariableEventHandler {
            params ["", "_message"];
            _message params [["_event", ""]];
            if ( _event in mptest_rackTraceEvents ) then {
                (format ["message %1 arrived, other handlers: %2", _event, _event call mptest_fnc_rackTraceHandlers]) call mptest_fnc_rackTraceLog;
            };
        };
    };
};

// changes, every frame
mptest_rackTraceListening = [];
mptest_rackTracePlayers = [];
mptest_rackTraceObjects = createHashMap;
[{
    // since when does ACRE2 listen on this machine?
    private _listening = mptest_rackTraceEvents select { (_x call mptest_fnc_rackTraceHandlers) > 0 };
    if ( _listening isNotEqualTo mptest_rackTraceListening ) then {
        mptest_rackTraceListening = _listening;
        (format ["ACRE2 listens to %1", _listening]) call mptest_fnc_rackTraceLog;
    };

    if ( isServer ) then {
        private _players = ([] call CBA_fnc_players) apply { [name _x, owner _x, local _x, _x getVariable ["acrex_relay_racksReady", false]] };
        if ( _players isNotEqualTo mptest_rackTracePlayers ) then {
            mptest_rackTracePlayers = _players;
            (format ["players [name, owner, local to the server, ready for racks] %1", _players]) call mptest_fnc_rackTraceLog;
        };
    };

    private _objects = (missionNamespace getVariable ["acrex_relay_relays", []]) apply { [format ["relay %1", _x get "id"], _x getOrDefault ["rackObject", objNull]] };
    _objects pushBack ["station", missionNamespace getVariable ["mptest_station", objNull]];
    {
        _x params ["_name", "_object"];
        if ( isNull _object ) then { continue };
        private _initPlayer = _object getVariable ["acre_sys_rack_initPlayer", objNull];
        private _state = [
            ["none", name _initPlayer] select !isNull _initPlayer,
            _object getVariable ["acre_sys_rack_initialized", false],
            +(_object getVariable ["acre_sys_rack_vehicleRacks", []])
        ];
        if ( _state isNotEqualTo (mptest_rackTraceObjects getOrDefault [_name, ["none", false, []]]) ) then {
            mptest_rackTraceObjects set [_name, _state];
            (format ["%1 [player ACRE2 picked, initialized, racks] %2, player local here %3, owner %4", _name, _state, !isNull _initPlayer && { local _initPlayer },
                ["-", owner _initPlayer] select (isServer && { !isNull _initPlayer })]) call mptest_fnc_rackTraceLog;
        };
    } forEach _objects;
}] call CBA_fnc_addPerFrameHandler;
