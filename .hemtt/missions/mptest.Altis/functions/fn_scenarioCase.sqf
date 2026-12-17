/*
* Author: Zorn
* The portable relay case (addon relay_portable) on a dedicated server with two clients, a round of its own:
* tools\mptest-local.ps1 -RelayCase. Part of mptest_fnc_scenario and only called from there: uses its local functions
* and variables (_fnc_ask, _fnc_check, _player1, ...). Client 1 acts, client 2 is the other player.
* The round ends at once when a case, a radio or a mounting is missing, or on a script error on any machine: throws the reason,
* mptest_fnc_scenario catches it.
* The cases have the numbers of the relay addon's list, those about mast changes come first; all are logged under R06.
*
* Arguments:
* 0: "before": before client 2 joins (case 10 needs a connected relay case then), "after": everything else <STRING>
*
* Return Value:
* None
*
* Example:
* "before" call mptest_fnc_scenarioCase;
*
* Public: No
*/

// everyone has to know a mounted radio this many ms after the player asked: ACRE2 first has to add its rack
#define MOUNT_LIMIT 4000
// the server has taken a radio out after this many ms, and the connection has to end
#define TAKE_LIMIT 1000
#define UNMOUNT_LIMIT 2000
// after a mast change the ground spike has to stand this close (m) to its first place
#define PLACE_LIMIT 0.5
// the cable starts this high (m) above the foot of the ground spike, with and without mast, give or take CABLE_LIMIT
#define CABLE_MAST 4.126
#define CABLE_SPIKE 0.033
#define CABLE_LIMIT 0.15
// it hangs loose: its way is longer than the straight one by this part of it, at most CABLE_DETOUR_MAX (m); with a mast it also
// hangs this far (m) below that line
#define CABLE_DETOUR 0.15
#define CABLE_DETOUR_MAX 0.25
#define CABLE_SAG 0.5
// the case rests for this many seconds: the end may move this far (m), and it stays the same rope
#define CABLE_REST 20
#define CABLE_REST_LIMIT 0.05
// it is held at both ends: no more than this (m) between an end and the next segment
#define CABLE_GAP 1
// the case is moved this far (m), the cable has to be laid again within CABLE_AGAIN ms
#define CABLE_MOVE 1.5
#define CABLE_AGAIN 3000

params ["_phase"];

private _fnc_act = { // [unit, step, arguments ...] -> answer
    params ["_unit"];
    [_unit, "relayCase", _this select [1], 60] call _fnc_ask
};
private _fnc_note = { ["R06", "INFO", "2P relay case, " + _this] call mptest_fnc_log };
// a script error anywhere (mptest_fnc_preInit)
private _fnc_errors = { if ( mptest_scriptError isNotEqualTo "" ) then { throw ("script error, " + mptest_scriptError) } };
private _fnc_verdict = { params ["_ok", "_text"]; ["R06", _ok, "relay case, " + _text] call _fnc_check };

// ms from one time to another, also over a full hour
private _fnc_since = { params ["_from", "_to"]; private _ms = _to - _from; if ( _ms < -1800000 ) then { _ms = _ms + 3600000 }; _ms };

private _fnc_machines = { [_player1, _player2] select { !isNull _x } };
// what the server and the clients know: [server, client 1, client 2], written to the log
private _fnc_states = {
    params ["_title"];
    call _fnc_errors;
    private _states = [[_case, _gsa, _radio] call mptest_fnc_caseState];
    { _states pushBack (([_x, "state", _case, _gsa, _radio] call _fnc_act) param [0, []]) } forEach (call _fnc_machines);
    { format ["%1, %2 | [case, racks, sent at once, mounted, connected: case, ground spike, antenna state [on, this one], cable ends, ropes, mounts shown, lid, racks reached from] %3", _title, ["server", "client 1", "client 2"] select _forEachIndex, _x] call _fnc_note } forEach _states;
    _states
};
// every machine: connected to this ground spike, with a cable
private _fnc_connected = {
    _this findIf { !((_x param [3, []]) isEqualTo [_radio] && { (_x select 4) isEqualTo _radio } && { (_x select 5) isEqualTo _radio } && { (_x select 6) isEqualTo [true, true] } && { (_x select 7) == 2 }) } == -1
};
// every machine shows this mount and this lid (0 closed, 1 open), and this many racks can be reached
private _fnc_shows = {
    params ["_states", "_mount", "_lid", "_racks"];
    // nobody uses a radio in Relay Mode
    if ( !isNull _case && { ([_case, 0] call acrex_racks_fnc_getMode) isEqualTo "relay" } ) then { _racks = 0 };
    _states findIf { (_x param [9, []]) isNotEqualTo [_mount] || { abs ((_x param [10, -1]) - _lid) > 0.01 } || { ({ _x isEqualTo ["external"] } count (_x param [11, []])) != _racks } } == -1
};
// every machine: ground spike free, no cable
private _fnc_free = { _this findIf { (_x param [5, "?"]) isNotEqualTo "" || { (_x select 7) != 0 } } == -1 };
private _fnc_disconnected = { (_this call _fnc_free) && { _this findIf { (_x select 4) isNotEqualTo "" || { (_x select 6) isNotEqualTo [false, false] } } == -1 } };

// a new case with a ground spike with mast next to it, set up by client 1: into _case and _gsa
private _spikeClass = "vhf30108Item";
// upright like one a player deploys (ACRE2 sys_gsa fnc_deploy), or tilted with the slope like one created without a direction
private _spikeUpright = true;
private _fnc_spike = {
    private _spike = createVehicle [_spikeClass, [(_site select 0) + 4, _site select 1, 0], [], 0, "CAN_COLLIDE"];
    if ( _spikeUpright ) then {
        _spike setDir 30;
        _spike setPosASL [(_site select 0) + 4, _site select 1, getTerrainHeightASL [(_site select 0) + 4, _site select 1]];
        _spike setVectorUp [0, 0, 1];
    };
    _spike
};
private _fnc_deploy = {
    private _place = [_site select 0, _site select 1, getTerrainHeightASL _site];
    _case = ([_player1, "deploy", _place] call _fnc_act) param [0, objNull];
    _gsa = call _fnc_spike;
    private _ready = [{ [_case] call acrex_racks_fnc_isRack && { [_case] call acre_api_fnc_areVehicleRacksInitialized } }, 60] call _fnc_waitFor;
    if ( !_ready ) then { throw format ["client 1 can't set up a case that gets ready within 60 s | %1", _case] };
    [_case, 0, "relay"] call acrex_racks_fnc_setMode;
    uiSleep 1;
};
// ACRE2 gives a new radio the state "no ground spike" and sends it up to 5 s late: a connection made before that would be
// lost on the server (case 12)
private _fnc_newRadio = {
    _radio = ([_player1, "giveRadio"] call _fnc_act) param [0, ""];
    if ( _radio isEqualTo "" ) then { throw "client 1 got no PRC-152" };
    uiSleep 7
};

private _fnc_watch = {
    ["start", _case, _gsa] call mptest_fnc_caseWatch;
    { [_x, "watch", _case, _gsa] call _fnc_act } forEach (call _fnc_machines);
};
private _fnc_unwatch = {
    private _changes = [["stop"] call mptest_fnc_caseWatch];
    { _changes pushBack (([_x, "stop"] call _fnc_act) param [0, []]) } forEach (call _fnc_machines);
    _changes
};
// ms after a time until the value (1 mounted radios, 2 connected: case, 3 connected: ground spike) was this one, per machine, -1: never
private _fnc_delays = {
    params ["_changes", "_from", "_index", "_value"];
    _changes apply {
        private _delay = -1;
        {
            private _ms = [_from, _x select 0] call _fnc_since;
            private _there = ((_x select 1) select _index) isEqualTo _value;
            // from before: 0 when it was like this already
            if ( _ms < 0 ) then { _delay = [-1, 0] select _there; continue };
            if ( _there && { _delay < 0 } ) exitWith { _delay = _ms };
        } forEach _x;
        _delay
    }
};

// the server refuses players who are too far from the case. And from kilometres away a client still shows the old mount
private _fnc_near = {
    if ( _this distance _case < 8 ) exitWith {};
    [_this, "teleport", [_site getPos [3, 180]]] call _fnc_ask;
    uiSleep 3;
};
// mount the radio, maybe with an event afterwards; how long until everyone knows it
private _fnc_mount = {
    params ["_title", "_unit", ["_event", objNull]];
    _unit call _fnc_near;
    call _fnc_watch;
    private _times = [_unit, "mount", _case, _radio, _event] call _fnc_act;
    uiSleep 7;
    private _changes = call _fnc_unwatch;
    private _delays = [_changes, _times param [0, 0], 1, [_radio]] call _fnc_delays;
    [_delays findIf { _x < 0 || { _x > MOUNT_LIMIT } } == -1, format ["%1 | everyone knows the mounted radio after [server, client 1, client 2] %2 ms (limit %3, -1: never), event after %4 ms",
        _title, _delays, MOUNT_LIMIT, if ( (_times param [1, -1]) < 0 ) then { "-" } else { _times call _fnc_since }]] call _fnc_verdict;
    if ( (_delays select 0) < 0 ) then { throw format ["%1: the radio '%2' didn't get into the case | slots %3", _title, _radio, _case getVariable ["acrex_racks_slots", []]] };
    if ( _delays findIf { _x < 0 } != -1 ) then { format ["%1, changes [ms since the full hour, [case, mounted, connected: case, ground spike]] | mounted at %2: %3", _title, _times param [0, 0], _changes] call _fnc_note };
};
private _fnc_unmount = {
    params ["_title", "_unit"];
    _unit call _fnc_near;
    call _fnc_watch;
    private _time = ([_unit, "unmount", _case] call _fnc_act) param [0, 0];
    uiSleep 4;
    private _changes = call _fnc_unwatch;
    private _out = [_changes, _time, 1, []] call _fnc_delays;
    private _ended = [_changes, _time, 3, ""] call _fnc_delays;
    [(_out select 0) >= 0 && { (_out select 0) <= TAKE_LIMIT } && { _ended findIf { _x < 0 || { _x > UNMOUNT_LIMIT } } == -1 },
        format ["%1 | [server, client 1, client 2]: radio out after %2 ms (server: limit %3), ground spike free after %4 ms (limit %5)", _title, _out, TAKE_LIMIT, _ended, UNMOUNT_LIMIT]] call _fnc_verdict;
};
private _fnc_event = { // [event, arguments] from client 1, then time to arrive
    ([_player1, "event"] + _this) call _fnc_act;
    uiSleep 3;
};
// both directions: [audible over the case, silent after the first second, text]
private _fnc_contact = {
    private _pair = [[_player1, _player2, 6] call _fnc_transmit, [_player2, _player1, 6] call _fnc_transmit];
    private _id = _case call _fnc_idOf;
    [
        _pair findIf { (_x select 1) <= 0 || { (_x select 3) isNotEqualTo _id } } == -1,
        _pair findIf { (_x param [13, 0]) > 0 } == -1,
        format ["1->2 and 2->1: quality %1, after the first second %2, relay %3 (the case is %4), over it from ms %5", _pair apply { _x select 1 }, _pair apply { _x param [13, 0] }, _pair apply { _x select 3 }, _id, _pair apply { _x select 7 }]
    ]
};

private _fnc_trace = { // [title, seconds]: into the log of every machine
    params ["_title", "_seconds"];
    { [_x, "trace", _title, _case, [_radio, _seconds]] call _fnc_act } forEach (call _fnc_machines);
    [_title, _case, _radio, _seconds] call mptest_fnc_caseTrace;
};
// how far the ground spike is from its first place on every machine, as a check
private _fnc_inPlace = {
    params ["_title", "_place"];
    private _where = [[getPosASL _gsa, local _gsa, vectorUp _gsa, vectorDir _gsa, getPosWorld _gsa]];
    { _where pushBack ([_x, "where", _gsa] call _fnc_act) } forEach (call _fnc_machines);
    private _off = _where apply { ((_x param [0, [0, 0, 0]]) vectorDistance _place) };
    [_off findIf { _x > PLACE_LIMIT } == -1, format ["%1 stands at the first place | [server, client 1, client 2] %2 m off (limit %3), local %4, positions %5", _title, _off, PLACE_LIMIT, _where apply { _x param [1, "?"] }, _where apply { _x param [0, "?"] }]] call _fnc_verdict;
    private _lean = _where apply { acos (1 min ((_x param [2, [0, 0, -1]]) vectorCos [0, 0, 1])) };
    [_lean findIf { _x > 1 } == -1, format ["%1 stands upright | [server, client 1, client 2] %2 degrees (limit 1), [vectorUp, vectorDir, getPosWorld] %3", _title, _lean, _where apply { _x select [2, 3] }]] call _fnc_verdict;
    if ( _off findIf { _x > PLACE_LIMIT } != -1 ) then { mptest_caseMastFailed = true };
};
// _unit takes the mast off or puts it on: the new ground spike (then in _gsa) stands at the first place and is connected, on every machine
private _fnc_changeMast = {
    params ["_title", "_mast", "_class", "_unit", "_place"];
    format ["11: %1, the old object | %2, [ASL, local, vectorUp, vectorDir, getPosWorld] %3", _title, typeOf _gsa, [getPosASL _gsa, local _gsa, vectorUp _gsa, vectorDir _gsa, getPosWorld _gsa]] call _fnc_note;
    ["11, " + _title, 3] call _fnc_trace;
    [_unit, "mast", _gsa, _mast] call _fnc_act;
    uiSleep 4;
    // ACRE2 creates a new object some metres off, the server puts it back to the first place: on every machine
    _gsa = (nearestObjects [_case, ["vhf30108Item", "vhf30108spike"], 50]) param [0, objNull];
    _states = ["11, " + _title] call _fnc_states;
    [format ["11: %1, the new object", _title], _place] call _fnc_inPlace;
    private _ok = typeOf _gsa isEqualTo _class && { _states call _fnc_connected };
    [_ok, format ["11: %1, the case is connected to the new object | %2, %3 m from the case, alive %4, damage %5", _title, typeOf _gsa, _case distance _gsa, alive _gsa, damage _gsa]] call _fnc_verdict;
    if !( _ok ) then { mptest_caseMastFailed = true };
    _ok
};

// the cable on every machine: exactly one, from the case to the connector of the ground spike (on top of the mast), hanging
// loose and held at both ends. Returns the end in the case, per machine: [net ID, ASL]
private _fnc_cable = {
    params ["_title"];
    private _cables = [[_case, _gsa] call mptest_fnc_caseCable];
    { _cables pushBack ([_x, "cable", _case, _gsa] call _fnc_act) } forEach (call _fnc_machines);
    private _mast = _gsa isKindOf "vhf30108Item";
    private _height = [CABLE_SPIKE, CABLE_MAST] select _mast;
    private _fnc_near = { _this >= 0 && { _this <= CABLE_LIMIT } };
    private _fnc_bad = { _cables findIf _this != -1 };
    private _places = !({
        _x params [["_ends", -1], ["_ropes", -1], ["_spikeEnd", [-1, -1]], ["_caseEnd", [-1, -1, -1]], ["_ropeEnds", [-1, -1]]];
        _ends != 2 || { _ropes != 1 } || { abs ((_spikeEnd select 0) - _height) > CABLE_LIMIT } || { !((_spikeEnd select 1) call _fnc_near) } || { !((_caseEnd select 0) call _fnc_near) } || { _ropeEnds findIf { !(_x call _fnc_near) } != -1 }
    } call _fnc_bad);
    [_places, format ["%1, one cable from the case to the connector of the ground spike | %2, expected %3 m above its foot (limit %4) | [server, client 1, client 2] [cable ends, ropes, [m above the foot, m beside its rod], [m from the case's antenna socket, m above the ground, attached to the case], rope's ends [m from the end at the case, m from the one at the connector]] %5", _title, typeOf _gsa, _height, CABLE_LIMIT, _cables apply { _x select [0, 5] }]] call _fnc_verdict;
    private _loose = !({
        (_x param [5, []]) params [["_segments", 0], ["_gapCase", -1], ["_gapSpike", -1], ["_detour", -1], ["_sag", -1], ["_straight", -1]];
        _segments < 3 || { _gapCase > CABLE_GAP } || { _gapSpike > CABLE_GAP } || { _detour <= ((CABLE_DETOUR * _straight) min CABLE_DETOUR_MAX) } || { _mast && { _sag <= CABLE_SAG } }
    } call _fnc_bad);
    [_loose, format ["%1, the cable hangs loose and is held at both ends | limits: detour over %2 of the straight way, at most %3 m, sag with mast over %4 m, gap up to %5 m | [server, client 1, client 2] [segments, gap at the case, gap at the ground spike, detour, sag, straight way] %6, m of rope %7", _title, CABLE_DETOUR, CABLE_DETOUR_MAX, CABLE_SAG, CABLE_GAP, _cables apply { _x param [5, []] }, _cables apply { _x param [6, -1] }]] call _fnc_verdict;
    _cables apply { [_x param [7, ""], _x param [8, []], (_x param [3, []]) param [2, 0]] }
};
private _fnc_picture = { // [name for the runner, unit that looks]
    params ["_name", "_unit"];
    [_unit, "look", _case, _gsa] call _fnc_act;
    ("PICTURE " + _name) call _fnc_runner;
    uiSleep 9;
};

private _site = (getPosATL relay_medium) getPos [20, 90];
// nothing but the cable: one mast off and on, then client 2 joins
private _cableOnly = "relay case cable" in (loadFile "scenario.txt");
// nothing but the cases 4, 15 and 16: mptest_fnc_scenarioOnly calls it then
private _rest = "only caserest" in (loadFile "scenario.txt");
// only the cases about mast changes, a case from the mission and a radio from a rack
private _short = "relay case short" in (loadFile "scenario.txt");

// the cases that can also run by themselves (-Only caserest)
private _states = [];
private _far = [];      // the two points of case 4
private _fnc_case4 = {
    // ---------------------------------------------------------------- 4 and 10: contact over the case
    {
        if ( _far isEqualTo [] ) then { _far = [_player1, "farPair", [_case, mptest_candidates getOrDefault [_x, []], _radio1], 300] call _fnc_ask };
    } forEach ["medium", "large"];
    if ( _far isEqualTo [] ) then {
        "4 and 10, not tested: no two points found that reach each other only over the case" call _fnc_note;
    } else {
        format ["4, points | [A, B, direct dBm, A to case, case to B, limit dBm, pairs calculated, ms per path] %1", _far] call _fnc_note;
        [_player1, "teleport", [_far select 0]] call _fnc_ask;
        [_player2, "teleport", [_far select 1]] call _fnc_ask;
        uiSleep 8;
        private _with = call _fnc_contact;
        [_with select 0, format ["4 and 10: contact over the case, also for the late joiner | %1", _with select 2]] call _fnc_verdict;

        if ( _short ) exitWith {};
        // without the ground spike it goes on over the radio's own antenna: how far that reaches is only written down
        ["acrex_racks_disconnect", [_case]] call _fnc_event;
        format ["4: over the radio's own antenna | %1", (call _fnc_contact) select 2] call _fnc_note;
        [_case, 0, "operator"] call acrex_racks_fnc_setMode;
        private _without = call _fnc_contact;
        [_without select 1, format ["4: no contact with the radio in Radio Operator Mode | %1", _without select 2]] call _fnc_verdict;

        [_case, 0, "relay"] call acrex_racks_fnc_setMode;
        ["acrex_racks_connect", [_case, _gsa, _player1]] call _fnc_event;
        private _again = call _fnc_contact;
        [_again select 0, format ["4 and 6: contact again after connecting again | %1", _again select 2]] call _fnc_verdict;
    };
};
private _fnc_case15 = {
    // ---------------------------------------------------------------- 15: two players at one case
    { [_x, "teleport", [_site getPos [2 + _forEachIndex, 180]]] call _fnc_ask } forEach [_player1, _player2];
    call _fnc_deploy;
    // to be talked over
    [_case, 0, "operator"] call acrex_racks_fnc_setMode;
    call _fnc_newRadio;
    private _other = ([_player2, "giveOther", "ACRE_PRC148"] call _fnc_act) param [0, ""];
    uiSleep 7;

    // both mount their radio at the same moment
    private _when = serverTime + 3;
    private _asks = [
        [_player1, "relayCase", ["mountAt", _case, _radio, _when]] call _fnc_send,
        [_player2, "relayCase", ["mountAt", _case, _other, _when]] call _fnc_send
    ];
    private _mounts = _asks apply { [_x, 30] call _fnc_answer };
    uiSleep 8;
    _states = ["15, both mounted at once"] call _fnc_states;
    private _inside = (_states select 0) param [3, []];
    private _outside = [_radio, _other] - _inside;
    private _kept = [
        (([_player1, "holds", "ACRE_PRC152"] call _fnc_act) param [0, []]) arrayIntersect [toLower _radio],
        (([_player2, "holds", "ACRE_PRC148"] call _fnc_act) param [0, []]) arrayIntersect [toLower _other]
    ];
    [count _inside == 1 && { _states findIf { (_x param [3, []]) isNotEqualTo _inside } == -1 } && { (_kept select 0) + (_kept select 1) isEqualTo (_outside apply { toLower _x }) },
        format ["15: two players mount a radio at the same moment, one goes in and the other stays with its player | asked at %1, in the case %2, still with client 1 and 2 %3", _mounts, _states apply { _x param [3, []] }, _kept]] call _fnc_verdict;
    private _mount = ["prc148", "prc152"] select (_inside isEqualTo [_radio]);
    [[_states, _mount, 1, 1] call _fnc_shows, format ["15: every machine shows the radio that went in (%1), in reach", _mount]] call _fnc_verdict;

    // both use it, client 2 closes the lid
    private _mounted = _inside param [0, ""];
    private _fnc_both = {
        [_player1, _player2] apply {
            ([_x, _this, _case, _mounted] call _fnc_act) params [["_uses", false], ["_seen", []]];
            private _client = [1, 2] select (_x isEqualTo _player2);
            { format ["15, use the radio %1, client %2, uses it %3 | [ms, rack, reachable, hearable, rack of this case, m away, allowed, radio exists, accessible radios, hearable radios, handler, racks with this radio, on foot, ACRE2's player] %4", _mounted, _client, _uses, _x] call _fnc_note } forEach _seen;
            _uses
        }
    };
    private _fnc_uses = { [_player1, _player2] apply { ([_x, "uses", _mounted] call _fnc_act) param [0, true] } };
    private _using = "use" call _fnc_both;
    [_using isEqualTo [true, true], format ["15: both players use the radio in the open case | %1", _using]] call _fnc_verdict;
    [_case, 0, "relay"] call acrex_racks_fnc_setMode;
    uiSleep 3;
    _using = call _fnc_uses;
    [_using isEqualTo [false, false], format ["15: switched to Relay Mode, both lose the radio | still in use %1", _using]] call _fnc_verdict;
    _using = "use" call _fnc_both;
    [_using isEqualTo [false, false], format ["15: nobody can use it in Relay Mode | %1", _using]] call _fnc_verdict;
    [_case, 0, "operator"] call acrex_racks_fnc_setMode;
    uiSleep 2;
    _using = "use" call _fnc_both;
    [_using isEqualTo [true, true], format ["15: back in Radio Operator Mode, both can use it | %1", _using]] call _fnc_verdict;
    [_player2, "event", "acrex_relay_portable_setLid", [_case, false]] call _fnc_act;
    uiSleep 4;
    _using = call _fnc_uses;
    [_using isEqualTo [false, false], format ["15: client 2 closes the lid, both lose the radio | still in use %1", _using]] call _fnc_verdict;
    _using = "use" call _fnc_both;
    [_using isEqualTo [false, false], format ["15: nobody can use it through the closed lid | %1", _using]] call _fnc_verdict;

    // packing the closed case with the radio in it
    [_player2, "event", "acrex_relay_portable_pack", [_player2, _case]] call _fnc_act;
    uiSleep 3;
    _states = ["15, closed, packed with the radio"] call _fnc_states;
    [_states findIf { !(_x param [0, false]) || { (_x param [3, []]) isNotEqualTo _inside } } == -1, "15: packing a closed case with a radio is refused, case and radio stay"] call _fnc_verdict;

    [_player1, "event", "acrex_relay_portable_setLid", [_case, true]] call _fnc_act;
    uiSleep 3;
    _using = "use" call _fnc_both;
    [_using isEqualTo [true, true], format ["15: lid open again, both can use the radio | %1", _using]] call _fnc_verdict;

    // both take the radio out at the same moment, three times: one of them gets it, with the ID it had
    private _class = ["ACRE_PRC148", "ACRE_PRC152"] select (_inside isEqualTo [_radio]);
    // the radios of this kind with both players; the same kind may be in their own equipment
    private _fnc_holds = { [_player1, _player2] apply { ([_x, "holds", _class] call _fnc_act) param [0, []] } };
    private _own = call _fnc_holds;
    for "_round" from 1 to 3 do {
        _when = serverTime + 3;
        _asks = [_player1, _player2] apply { [_x, "relayCase", ["takeAt", _case, _mounted, _when]] call _fnc_send };
        private _times = _asks apply { ([_x, 30] call _fnc_answer) param [0, -1] };
        // ACRE2's server looks for duplicates every 10 s and gives them a new ID
        uiSleep 13;
        private _holds = call _fnc_holds;
        private _new = [(_holds select 0) - (_own select 0), (_holds select 1) - (_own select 1)];
        _states = [format ["15, both took the radio out, round %1", _round]] call _fnc_states;
        [(_new select 0) + (_new select 1) isEqualTo [toLower _mounted] && { _states findIf { (_x param [3, [""]]) isNotEqualTo [] } == -1 },
            format ["15: both take the radio out at the same moment, round %1, one gets it and the case is empty everywhere | %2 ms apart, radio %3, new with client 1 and 2: %4", _round, round (1000 * abs ((_times select 0) - (_times select 1))), _mounted, _new]] call _fnc_verdict;
        if ( _round == 1 ) then {
            // both used it until then
            private _still = call _fnc_uses;
            [_still isEqualTo [false, false], format ["15: taken out while both players used it, nobody uses it any more | client 1 and 2 %1", _still]] call _fnc_verdict;
        };
        private _holder = [_player1, _player2] param [_new findIf { _x isNotEqualTo [] }, objNull];
        if ( _round == 3 || { isNull _holder } ) exitWith {};
        [_holder, "mountAt", _case, _mounted, serverTime] call _fnc_act;
        uiSleep 4;
    };
    _when = serverTime + 3;
    _asks = [_player1, _player2] apply { [_x, "relayCase", ["eventAt", "acrex_relay_portable_pack", [_x, _case], _when]] call _fnc_send };
    { [_x, 30] call _fnc_answer } forEach _asks;
    uiSleep 4;
    private _haves = [_player1, _player2] apply { [_x, "have", _radio] call _fnc_act };
    // the ground around both is the same
    [isNull _case && { ((_haves select 0) param [3, -9]) + ((_haves select 1) param [3, -9]) + ((_haves select 0) param [4, -9]) == 1 },
        format ["15: both pack at the same moment, the case is gone and there's exactly one item | [with the player, on the ground] %1", _haves apply { _x select [3, 2] }]] call _fnc_verdict;
    { [_x, "clear"] call _fnc_act } forEach [_player1, _player2];
    { if !( isNull _x ) then { deleteVehicle _x } } forEach [_case, _gsa];
};
private _fnc_case16 = {
    // ---------------------------------------------------------------- 16: the radios whose plug doesn't fit a ground spike. The last one: client 1 starts with an empty
    // backpack, its own radio goes too
    private _setUp = [_player1, "racks", ["setUp"], 60] call _fnc_ask;
    if !( _setUp param [0, false] ) then { throw format ["client 1 isn't set up for case 16 | %1", _setUp] };
    { [_x, "teleport", [_site getPos [3 + 2 * _forEachIndex, 180]]] call _fnc_ask } forEach [_player1, _player2];
    uiSleep 2;
    call _fnc_deploy;
    {
        _x params ["_class", "_mount"];
        _radio = ([_player1, "giveOther", _class] call _fnc_act) param [0, ""];
        if ( _radio isEqualTo "" ) then { throw format ["client 1 got no %1", _class] };
        _radio = toLower _radio;
        uiSleep 7;
        [format ["16: %1, mount and connect", _class], _player1, ["acrex_racks_connect", [_case, _gsa, _player1]]] call _fnc_mount;
        _states = [format ["16, %1, connected", _class]] call _fnc_states;
        [_states call _fnc_connected && { [_states, _mount, 1, 1] call _fnc_shows }, format ["16: %1 on the ground spike, with its mount, on every machine", _class]] call _fnc_verdict;
        [format ["16, %1, take it out", _class], _player1] call _fnc_unmount;
        private _own = ([_player1, "have", _radio] call _fnc_act) select [0, 2];
        [(_own param [0, false]) && { !((_own param [1, ""]) in ["", "ACRE_643CM_VHF_TNC"]) }, format ["16: %1 is with client 1 again, with its own antenna | [has it, its antenna] %2", _class, _own]] call _fnc_verdict;
        ["acrex_racks_disconnect", [_case]] call _fnc_event;
    } forEach [["ACRE_PRC77", "prc77"], ["ACRE_SEM70", "sem70"]];
    [_player1, "clear"] call _fnc_act;
    { if !( isNull _x ) then { deleteVehicle _x } } forEach [_case, _gsa];
};

// ---------------------------------------------------------------- before client 2: a connected case for the late joiner
if ( _phase isEqualTo "before" ) exitWith {
    mptest_caseMastFailed = false;
    private _case = objNull;
    private _gsa = objNull;
    private _radio = "";
    [_player1, "teleport", [_site getPos [3, 180]]] call _fnc_ask;
    // the first change starts from a tilted one here, in case 11 from an upright one
    _spikeUpright = _cableOnly;
    call _fnc_deploy;
    _spikeUpright = true;
    call _fnc_newRadio;
    ["10, before client 2 joins, mount and connect", _player1, ["acrex_racks_connect", [_case, _gsa, _player1]]] call _fnc_mount;
    private _states = ["10, before client 2 joins"] call _fnc_states;
    [_states call _fnc_connected, "10: connected before client 2 joins"] call _fnc_verdict;
    private _place = getPosASL _gsa;
    if !( _rest ) then {
        "10, connected with mast" call _fnc_cable;
        if ( _cableOnly ) then { ["cablemast", _player1] call _fnc_picture };
        ["mast taken off before client 2 joins", false, "vhf30108spike", _player1, _place] call _fnc_changeMast;
        "10, mast taken off" call _fnc_cable;
        if ( _cableOnly ) then { ["cablespike", _player1] call _fnc_picture };
        ["mast put on before client 2 joins", true, "vhf30108Item", _player1, _place] call _fnc_changeMast;
        "10, mast put on" call _fnc_cable;
    };

    // a second one as from the mission, closed and with a radio: what the late joiner sees of it
    private _closed = objNull;
    if !( _cableOnly || _rest ) then {
        _closed = createVehicle ["acrex_relay_portable_deployed_sand", [(_site select 0) - 6, _site select 1, 0], [], 0, "CAN_COLLIDE"];
        _closed setVariable ["acrex_relay_portable_radio", "ACRE_PRC148", true];
        [{ (([_closed] call acrex_racks_fnc_getRadios) param [0, ""]) isNotEqualTo "" }, 60] call _fnc_waitFor;
    };
    mptest_caseBefore = [_case, _gsa, _radio, _place, _closed];
    // the server lays the cable again when client 2 joins: what client 1 sees of it
    [_player1, "cableWatch", _case, _gsa] call _fnc_act;
};

mptest_caseBefore params ["_case", "_gsa", "_radio", "_place", "_closed"];
// the medium one stands 20 m from the case: the contact has to go over the case
{ [_player1, "switchRelay", [_x, false]] call _fnc_ask } forEach [relay_medium, relay_large];

if ( _rest ) exitWith {
    call _fnc_case4;
    { if !( isNull _x ) then { deleteVehicle _x } } forEach [_case, _gsa];
    { [_x, "teleport", [_site getPos [3 + 2 * _forEachIndex, 180]]] call _fnc_ask } forEach [_player1, _player2];
    uiSleep 2;
    call _fnc_case15;
    call _fnc_case16;
    call _fnc_errors;
};

// ---------------------------------------------------------------- 10: what the late joiner knows
_states = ["10, client 2 joined late"] call _fnc_states;
private _racks = _states apply { _x param [1, []] };
[_states call _fnc_connected && { count (_racks select 0) == 1 } && { _racks findIf { _x isNotEqualTo (_racks select 0) } == -1 } && { (_states select 2) param [2, false] },
    "10: the late joiner knows rack, radio, connection and cable, and sends the rack's changes at once"] call _fnc_verdict;

[[_states, "prc152", 1, 1] call _fnc_shows, "10: every machine, also the late joiner, shows the PRC-152 in the open case, in reach"] call _fnc_verdict;
if !( isNull _closed ) then {
    private _seen = [[_closed, objNull, ""] call mptest_fnc_caseState];
    { _seen pushBack (([_x, "state", _closed, objNull, ""] call _fnc_act) param [0, []]) } forEach (call _fnc_machines);
    [[_seen, "prc148", 0, 0] call _fnc_shows, format ["10: a closed case from the mission with a PRC-148, also for the late joiner | [server, client 1, client 2] [mounts shown, lid, racks reached from] %1", _seen apply { _x select [9, 3] }]] call _fnc_verdict;
    deleteVehicle _closed;
};
["acrex_relay_portable_setLid", [_case, false]] call _fnc_event;
_states = ["10, lid closed"] call _fnc_states;
[[_states, "prc152", 0, 0] call _fnc_shows && { _states call _fnc_connected }, "10: lid closed on every machine, no rack in reach, still connected"] call _fnc_verdict;
// 4 and 10: the contact over the case is checked with the lid closed
["10: client 2 joined after two mast changes, the ground spike", _place] call _fnc_inPlace;
if !( _states call _fnc_connected ) then { mptest_caseMastFailed = true };

"10, client 2 joined after two mast changes" call _fnc_cable;
private _seen = ([_player1, "cableSeen"] call _fnc_act) param [0, []];
format ["10, the cable laid again when client 2 joined, on client 1, who was there before | [ms since it changed, ropes, [m from the end at the case, m from the connector], sag in m]: %1", _seen] call _fnc_note;
// a case that isn't connected has no cable to look at
if ( _cableOnly || { !_short && { _states call _fnc_connected } } ) then {
    { [_x, "teleport", [_site getPos [3 + 2 * _forEachIndex, 180]]] call _fnc_ask } forEach [_player1, _player2];
    // on the slope: the end in the case only lies on the ground, it must not slide, and the server must not lay the cable again
    private _fnc_rope = { (_case getVariable ["acrex_racks_cable", []]) param [0, objNull] };
    private _before = "10, case at rest, start" call _fnc_cable;
    private _rope = call _fnc_rope;
    private _casePlace = getPosASL _case;
    private _restStart = diag_tickTime;
    private _ropes = [_rope];
    ["cableclient2", _player2] call _fnc_picture;
    while { diag_tickTime < _restStart + CABLE_REST } do {
        uiSleep 0.5;
        _ropes pushBackUnique (call _fnc_rope);
    };
    private _after = "10, case at rest, end" call _fnc_cable;
    _ropes pushBackUnique (call _fnc_rope);
    [!isNull _rope && { count _ropes == 1 }, format ["10: case at rest for %1 s, the same rope on the server | ropes %2, case moved by %3 m", CABLE_REST, _ropes, (getPosASL _case) vectorDistance _casePlace]] call _fnc_verdict;
    private _drift = [];
    {
        _x params ["_id", "_pos"];
        (_before select _forEachIndex) params ["_idBefore", "_posBefore"];
        _drift pushBack (if ( _id isEqualTo "" || { _id isNotEqualTo _idBefore } || { count _pos != 3 } || { count _posBefore != 3 } ) then { -1 } else { _pos vectorDistance _posBefore });
    } forEach _after;
    [_drift findIf { _x < 0 || { _x > CABLE_REST_LIMIT } } == -1, format ["10: case at rest for %1 s, the end in the case stays where it is | [server, client 1, client 2] moved by %2 m (limit %3, -1: another one or none), [net ID, ASL] %4, before %5", CABLE_REST, _drift, CABLE_REST_LIMIT, _after, _before]] call _fnc_verdict;
    [_after findIf { (_x select 2) != 1 } == -1, format ["10: case at rest for %1 s, the end is attached to the case, so it can't fall | [server, client 1, client 2] %2", CABLE_REST, _after apply { _x select 2 }]] call _fnc_verdict;
    private _first = _after apply { _x select 0 };

    // moved like by a player who puts it down somewhere else: one new cable, at the new place
    private _old = _first select 0;
    private _place = getPosASL _case;
    private _new = [_place select 0, (_place select 1) + CABLE_MOVE, 0];
    _new set [2, (_place select 2) + getTerrainHeightASL _new - getTerrainHeightASL _place];
    private _start = diag_tickTime;
    _case setPosASL _new;
    private _laid = [{
        private _id = ([_case, _gsa] call mptest_fnc_caseCable) select 7;
        _id isNotEqualTo "" && { _id isNotEqualTo _old }
    }, 5] call _fnc_waitFor;
    private _ms = round ((diag_tickTime - _start) * 1000);
    [_laid && { _ms <= CABLE_AGAIN }, format ["10: case moved by %1 m, the cable is laid again | after %2 ms (limit %3), case from %4 to %5", CABLE_MOVE, _ms, CABLE_AGAIN, _place, getPosASL _case]] call _fnc_verdict;
    uiSleep 5;
    private _moved = ("10, case moved" call _fnc_cable) apply { _x select 0 };
    [_moved findIf { _x isEqualTo "" || { _x in _first } } == -1, format ["10: case moved, a new cable on every machine | net ID of its end at the case %1, before %2", _moved, _first]] call _fnc_verdict;
    _states = ["10, case moved"] call _fnc_states;
    [_states call _fnc_connected, "10: case moved, still connected everywhere"] call _fnc_verdict;

    ["acrex_racks_disconnect", [_case]] call _fnc_event;
    _states = ["10, disconnected"] call _fnc_states;
    [_states call _fnc_disconnected, "10: disconnected, ground spike free and cable gone everywhere"] call _fnc_verdict;
    if ( _cableOnly ) exitWith {};

    ["acrex_racks_connect", [_case, _gsa, _player1]] call _fnc_event;
    _states = ["10, connected again"] call _fnc_states;
    [_states call _fnc_connected, "10: connected again at the new place"] call _fnc_verdict;
};
if ( _cableOnly ) exitWith { { if !( isNull _x ) then { deleteVehicle _x } } forEach [_case, _gsa] };

call _fnc_case4;
["acrex_relay_portable_setLid", [_case, true]] call _fnc_event;
["10: client 2, who joined late, takes the radio out", _player2] call _fnc_unmount;
_states = ["10, after client 2 took the radio out"] call _fnc_states;
[[_states, "empty", 1, 0] call _fnc_shows && { _states findIf { (_x param [1, [""]]) isNotEqualTo [] } == -1 }, "10: radio taken out, every machine shows the empty slot, its rack is gone"] call _fnc_verdict;
format ["10, the empty slot on client 2, who joined late | [radio shown according to the addon, according to the housing, radio models, local here, [mount, source phase, phase]] %1", [_player2, "look2", _case] call _fnc_act] call _fnc_note;
{ deleteVehicle _x } forEach [_case, _gsa];
{ [_x, "teleport", [_site getPos [3 + 2 * _forEachIndex, 180]]] call _fnc_ask } forEach [_player1, _player2];
uiSleep 2;

// ---------------------------------------------------------------- 11: mast off and on while connected, twice, a dropped radio
private _fnc_connectedCase = {
    call _fnc_deploy;
    call _fnc_newRadio;
    ["11, mount and connect", _player1, ["acrex_racks_connect", [_case, _gsa, _player1]]] call _fnc_mount;
};
call _fnc_connectedCase;
_place = getPosASL _gsa;
{
    _x params ["_title", "_mast", "_class", "_client"];
    _title = format ["%1 by client %2", _title, _client];
    if ( [_title, _mast, _class, [_player1, _player2] select (_client - 1), _place] call _fnc_changeMast ) then { continue };

    // not connected: then nothing of the connection may be left
    [_states findIf { (_x select 4) isNotEqualTo "" || { !((_x select 5) in ["", "gone"]) } || { (_x select 6) isNotEqualTo [false, false] } || { (_x select 7) != 0 } } == -1,
        format ["11: %1, not connected, but no cable and no half connection left | cable ends [server, client 1, client 2] %2", _title, _states apply { _x select 7 }]] call _fnc_verdict;

    // what a second try does, then go on with a new case
    [format ["11, %1, before the second connect", _title], 0] call _fnc_trace;
    ["acrex_racks_connect", [_case, _gsa, _player1]] call _fnc_event;
    _states = [format ["11, %1, connected by hand", _title]] call _fnc_states;
    format ["11, %1 | connected by hand afterwards: %2", _title, _states call _fnc_connected] call _fnc_note;
    { if !( isNull _x ) then { deleteVehicle _x } } forEach ([_case, _gsa] + allMissionObjects "acre_sys_core_connectorHelper");
    uiSleep 2;
    // the next change needs what this one should have left: ACRE2 offers no mast for a ground spike that has one
    _spikeClass = _class;
    call _fnc_connectedCase;
    _spikeClass = "vhf30108Item";
    _place = getPosASL _gsa;
} forEach [["mast taken off", false, "vhf30108spike", 1], ["mast put on", true, "vhf30108Item", 1], ["mast taken off", false, "vhf30108spike", 2], ["mast put on", true, "vhf30108Item", 2]];

["11, take the radio out", _player1] call _fnc_unmount;
private _holder = ([_player1, "drop", _radio] call _fnc_act) param [0, objNull];
private _picked = ([_player2, "pickUp", _radio, _holder] call _fnc_act) param [0, false];
[_picked, "11: client 2 has the radio client 1 dropped"] call _fnc_verdict;
if ( _picked ) then {
    ["11, before client 2 connects", 0] call _fnc_trace;
    ["11: mounted by client 2, then connected", _player2, ["acrex_racks_connect", [_case, _gsa, _player2]]] call _fnc_mount;
    _states = ["11, mounted by client 2"] call _fnc_states;
    [_states call _fnc_connected, "11: connected with the radio client 2 mounted"] call _fnc_verdict;
};
{ if !( isNull _x ) then { deleteVehicle _x } } forEach [_case, _gsa];

// both directions at the points of case 4: there is no contact without the case
private _fnc_contactAt = {
    params ["_title"];
    if ( _far isEqualTo [] ) exitWith { format ["%1, contact not tested: no points", _title] call _fnc_note };
    { [[_player1, _player2] select _forEachIndex, "teleport", [_x]] call _fnc_ask } forEach (_far select [0, 2]);
    uiSleep 8;
    private _contact = call _fnc_contact;
    [_contact select 0, format ["%1, contact both ways over the case | %2", _title, _contact select 2]] call _fnc_verdict;
    // too slow or not at all? The first signal at a new place can take ACRE2 seconds (4.2 s in case 12 on 2026-12-16)
    if !( _contact select 0 ) then { format ["%1, once more | %2", _title, (call _fnc_contact) select 2] call _fnc_note };
};

// ---------------------------------------------------------------- 13: a case from the mission with a radio, connected at the start. Its radio gets its ID later
isNil {
    _gsa = call _fnc_spike;
    _case = createVehicle ["acrex_relay_portable_deployed_olive", [_site select 0, _site select 1, 0], [], 0, "CAN_COLLIDE"];
    _case setVariable ["acrex_relay_portable_radio", "ACRE_PRC152", true];
    _case setVariable ["acrex_relay_portable_connectAtStart", true, true];
    _case setVariable ["acrex_relay_portable_mode", "relay", true];
};
private _start = diag_tickTime;
private _fnc_readRadio = { _radio = ([_case] call acrex_racks_fnc_getRadios) param [0, ""] };
private _fnc_ready = { (_states call _fnc_connected) && { (toLower _radio) find "_id_" != -1 } };
private _firstReady = -1;
private _lost = false;
for "_second" from 1 to 40 do {
    waitUntil { uiSleep 0.05; diag_tickTime - _start >= _second };
    call _fnc_readRadio;
    _states = [format ["13, after %1 s", round (diag_tickTime - _start)]] call _fnc_states;
    private _ready = call _fnc_ready;
    if ( _ready && { _firstReady < 0 } ) then { _firstReady = round (diag_tickTime - _start) };
    if ( !_ready && { _firstReady >= 0 } ) then { _lost = true };
    // 20 s in all, and 10 s more than it took to connect
    if ( diag_tickTime - _start > (20 max (_firstReady + 10)) ) exitWith {};
};
[call _fnc_ready && { !_lost }, format ["13: radio and connection at the start | radio '%1', connected everywhere after %2 s (-1: never), lost again meanwhile %3", _radio, _firstReady, _lost]] call _fnc_verdict;
"13" call _fnc_contactAt;
["acrex_racks_disconnect", [_case]] call _fnc_event;
_states = ["13, disconnected"] call _fnc_states;
[_states call _fnc_disconnected, "13: disconnected, ground spike free and cable gone everywhere"] call _fnc_verdict;
{ if !( isNull _x ) then { deleteVehicle _x } } forEach [_case, _gsa];

// ---------------------------------------------------------------- 14: a player transmits and receives with a radio that was in a rack, no relay in use.
// ACRE2's findAntenna must not log an error then: the script errors in the RPTs count, this test doesn't call it here by itself
{ [_x, "teleport", [_site getPos [3 + 200 * _forEachIndex, 180]]] call _fnc_ask } forEach [_player1, _player2];
call _fnc_deploy;
call _fnc_newRadio;
["14: mount", _player1] call _fnc_mount;
["14, take it out again", _player1] call _fnc_unmount;
{ if !( isNull _x ) then { deleteVehicle _x } } forEach [_case, _gsa];
uiSleep 2;
private _heard = call {
    private _radio1 = _radio;
    [[_player1, _player2, 6] call _fnc_transmit, [_player2, _player1, 6] call _fnc_transmit]
};
[_heard findIf { (_x select 1) <= 0 } == -1, format ["14: 200 m apart, client 1 with radio '%1' that was in a rack | 1->2 and 2->1: quality %2", _radio, _heard apply { _x select 1 }]] call _fnc_verdict;

// the cases below have nothing to do with mast changes. With a fault there they would have to be repeated anyway
if ( _short || { mptest_caseMastFailed } ) exitWith {
    format ["cases 1 to 9, 12 and 15 not run | short round %1, fault after a mast change %2", _short, mptest_caseMastFailed] call _fnc_note;
};
{ [_x, "teleport", [_site getPos [3 + 2 * _forEachIndex, 180]]] call _fnc_ask } forEach [_player1, _player2];
uiSleep 2;

call _fnc_case15;

// ---------------------------------------------------------------- 1: set up
call _fnc_deploy;
_radio = "";
_states = ["1, set up by client 1"] call _fnc_states;
_racks = _states apply { _x param [1, []] };
[_states findIf { !(_x param [0, false]) } == -1 && { _racks findIf { _x isNotEqualTo [] } == -1 } && { _states findIf { (_x param [3, [""]]) isNotEqualTo [] } == -1 } && { count allMissionObjects "acrex_relay_portable_deployed_olive" == 1 },
    "1: one case, empty everywhere, no ACRE2 rack yet"] call _fnc_verdict;

// ---------------------------------------------------------------- 2 and 3: mount, connect half a second later
call _fnc_newRadio;
["2: mounted by client 1", _player1] call _fnc_mount;
["2, take it out again", _player1] call _fnc_unmount;
["2 and 3: mounted again, then connected", _player1, ["acrex_racks_connect", [_case, _gsa, _player1]]] call _fnc_mount;
_states = ["3, connected"] call _fnc_states;
[_states call _fnc_connected, "3: connected, the same everywhere, with cable"] call _fnc_verdict;

// ---------------------------------------------------------------- 5: the player who mounted the radio goes away
[_player1, "teleport", [_site getPos [40, 180]]] call _fnc_ask;
uiSleep 6;
_states = ["5, client 1 is 40 m away"] call _fnc_states;
[_states call _fnc_connected, "5: still connected with client 1 40 m away"] call _fnc_verdict;
[_player1, "teleport", [_site getPos [3, 180]]] call _fnc_ask;

// ---------------------------------------------------------------- 6: disconnect and connect again
["acrex_racks_disconnect", [_case]] call _fnc_event;
_states = ["6, disconnected"] call _fnc_states;
[_states call _fnc_disconnected, "6: disconnected, ground spike free and cable gone everywhere"] call _fnc_verdict;
["acrex_racks_connect", [_case, _gsa, _player1]] call _fnc_event;
_states = ["6, connected again"] call _fnc_states;
[_states call _fnc_connected, "6: connected again"] call _fnc_verdict;

// ---------------------------------------------------------------- 7: packing with a radio inside
["7, take the radio out", _player1] call _fnc_unmount;
{
    _x params ["_title", "_early"];
    if ( _early ) then {
        ["7: mounted, pack half a second later", _player1, ["acrex_relay_portable_pack", [_player1, _case]]] call _fnc_mount;
    } else {
        ["acrex_relay_portable_pack", [_player1, _case]] call _fnc_event;
    };
    _states = ["7, " + _title] call _fnc_states;
    private _have = [_player1, "have", _radio] call _fnc_act;
    [_states findIf { !(_x param [0, false]) || { (_x select 3) isNotEqualTo [_radio] } } == -1 && { (_have param [3, -1]) + (_have param [4, -1]) == 0 },
        format ["7: packing refused, %1 | packed cases with client 1 and on the ground %2", _title, _have select [3, 2]]] call _fnc_verdict;
} forEach [["half a second after mounting", true], ["later", false]];

// ---------------------------------------------------------------- 8: take the radio out while connected, then pack
if !( isNull _case ) then {
    ["acrex_racks_connect", [_case, _gsa, _player1]] call _fnc_event;
    _states = ["8, connected"] call _fnc_states;
    private _before = _states call _fnc_connected;
    ["8: radio taken out while connected", _player1] call _fnc_unmount;
    // the case stays connected without a radio
    ["acrex_racks_disconnect", [_case]] call _fnc_event;
    _states = ["8, radio taken out"] call _fnc_states;
    private _have = [_player1, "have", _radio] call _fnc_act;
    [_before && { _states call _fnc_disconnected } && { _have param [0, false] } && { (_have select 1) isNotEqualTo "" } && { (_have select 1) isEqualTo (_have select 2) },
        format ["8: disconnected, client 1 has the radio with its own antenna | connected before %1, [has it, its antenna, antenna of the other PRC-152] %2", _before, _have select [0, 3]]] call _fnc_verdict;

    ["acrex_relay_portable_pack", [_player1, _case]] call _fnc_event;
    _states = ["8, packed"] call _fnc_states;
    _have = [_player1, "have", _radio] call _fnc_act;
    [_states findIf { _x param [0, true] } == -1 && { (_have param [3, 0]) + (_have param [4, 0]) == 1 },
        format ["8: packed, case gone everywhere, exactly one item | with client 1 and on the ground %1", _have select [3, 2]]] call _fnc_verdict;
    [_player1, "clear"] call _fnc_act;
};
{ if !( isNull _x ) then { deleteVehicle _x } } forEach [_case, _gsa];

// ---------------------------------------------------------------- 9: a connected case is deleted
{
    _x params ["_title", "_onClient"];
    call _fnc_deploy;
    call _fnc_newRadio;
    [format ["9, %1, mount and connect", _title], _player1, ["acrex_racks_connect", [_case, _gsa, _player1]]] call _fnc_mount;
    _states = [format ["9, %1, before", _title]] call _fnc_states;
    private _before = _states call _fnc_connected;
    if ( _onClient ) then { [_player2, "delete", [_case]] call _fnc_ask } else { deleteVehicle _case };
    uiSleep 4;
    _states = [format ["9, %1, after", _title]] call _fnc_states;
    [_before && { _states findIf { _x param [0, true] } == -1 } && { _states call _fnc_free },
        format ["9: %1, ground spike free and cable gone | connected before %2", _title, _before]] call _fnc_verdict;
    { if !( isNull _x ) then { deleteVehicle _x } } forEach ([_gsa] + allMissionObjects "acre_sys_core_connectorHelper");
    uiSleep 2;
} forEach [["deleted by the server", false], ["deleted by client 2", true]];

// ---------------------------------------------------------------- 12: a radio that is only a moment old: it has to work like any other
call _fnc_deploy;
_radio = ([_player1, "giveRadio"] call _fnc_act) param [0, ""];
["12: a radio that is only a moment old", _player1, ["acrex_racks_connect", [_case, _gsa, _player1]]] call _fnc_mount;
private _soon = (["12, after 7 s"] call _fnc_states) call _fnc_connected;
// the addon waits for the first states of the radio, they take up to 5 s
uiSleep 3;
_states = ["12, after 10 s"] call _fnc_states;
[_states call _fnc_connected, format ["12: connected everywhere after 10 s | after 7 s already %1", _soon]] call _fnc_verdict;
uiSleep 12;
_states = ["12, after 22 s"] call _fnc_states;
[_states call _fnc_connected, "12: still connected everywhere after 22 s"] call _fnc_verdict;
"12" call _fnc_contactAt;

["acrex_racks_disconnect", [_case]] call _fnc_event;
_states = ["12, disconnected"] call _fnc_states;
[_states call _fnc_disconnected, "12: disconnected, ground spike free and cable gone everywhere"] call _fnc_verdict;
["acrex_racks_connect", [_case, _gsa, _player1]] call _fnc_event;
_states = ["12, connected again"] call _fnc_states;
[_states call _fnc_connected, "12: connected again"] call _fnc_verdict;
"12, connected again" call _fnc_contactAt;
{ if !( isNull _x ) then { deleteVehicle _x } } forEach [_case, _gsa];

call _fnc_case16;
call _fnc_errors;
