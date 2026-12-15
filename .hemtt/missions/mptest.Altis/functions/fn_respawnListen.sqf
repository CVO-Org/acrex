/*
* Author: Zorn
* Does the relay come in late for a listener with a new radio? One run of the respawn check, on the listening client
* (scheduled, called by mptest_fnc_scenarioClient): the player dies and comes back, or only gets a new PRC-152, while the
* other player transmits, or right before. Writes down every request for the direct signal and what the relay addon
* knew at that moment.
* t0 is the first frame in which the player is alive at the place, with the ID of the new PRC-152 and an antenna for the
* relay addon. All times are in ms after t0, so what happened before has negative times.
*
* Arguments:
* 0: "respawn" or "radio" <STRING>
* 1: The other player transmits the whole time; otherwise only once the new radio is there <BOOL>
* 2: Teleport with the new radio, [] for none <ARRAY>
* 3: Speaker ID of the transmitting client <NUMBER>
* 4: Transmitting unit <OBJECT>
* 5: Transmitting radio <STRING>
* 6: ID of the relay <NUMBER>
* 7: Seconds to listen after t0 <NUMBER>
* 8: Speaker ID of this client <NUMBER>
*
* Return Value:
* [ms until the relay was heard (-1: never), valid: alive since t0 and both relay estimates have contact, [[ms, event], ...],
*  [[ms, listener radio, alive, position, [estimate transmitter -> relay, relay -> listener, direct], rejected relays, ms it took (-1: still running), dBm], ...],
*  [[ms sent, ms answered ("open": not yet), leg, dBm], ...], [[ms, quality, dBm, relay], ...], [[ms, length in ms], ...] (gaps afterwards), fps,
*  rejected relays at t0] <ARRAY>
*
* Example:
* ["respawn", false, [], 103, _speaker, "acre_prc152_id_1", 0, 12, 104] call mptest_fnc_respawnListen
*
* Public: No
*/

params ["_mode", "_running", "_target", "_speakerId", "_speaker", "_radio", "_relayId", "_seconds", "_ownId"];

mptest_trace = createHashMapFromArray [
    ["zero", diag_tickTime], ["rejected", []], ["radio", _radio], ["relay", _relayId], ["speaker", _speaker],
    ["rx", ""], ["alive", true], ["ready", -1], ["first", -1], ["gap", -1], ["gaps", []], ["frames", 0],
    ["asked", false], ["requests", []], ["events", []], ["legs", []], ["legStates", createHashMap], ["contacts", []], ["value", []]
];

private _fnc_event = {
    (mptest_trace get "events") pushBack [round ((diag_tickTime - (mptest_trace get "zero")) * 1000), _this];
};
private _fnc_newRadio = {
    (([] call acre_api_fnc_getCurrentRadioList) select { ([_x] call acre_api_fnc_getBaseRadio) isEqualTo "ACRE_PRC152" }) param [0, ""]
};
private _fnc_talk = {
    isNil {
        acre_sys_core_previousSortedParams = [[], []];
        [str _speakerId, "0", netId _speaker, "1", _radio] call acre_sys_core_fnc_remoteStartSpeaking;
        "transmission starts" call _fnc_event;
    };
};

// what the relay addon knew when ACRE2 was asked for the direct signal
mptest_traceRequest = {
    private _radio = mptest_trace get "radio";
    private _relay = mptest_trace get "relay";
    // the listener's radio: the pair that was asked for last
    private _rx = "?";
    private _last = -1e7;
    {
        if ( (_x find (_radio + ">")) == 0 && { (_y select 0) > _last } ) then { _last = _y select 0; _rx = (_x splitString ">") select 1 };
    } forEach (missionNamespace getVariable ["acrex_relay_directQuality", createHashMap]);
    private _estimates = [
        format ["acrex_relay_estimate_%1_%2", _radio, _relay],
        format ["acrex_relay_estimate_%1_%2", _relay, _rx],
        format ["acrex_relay_estimate_%1_%2", _radio, _rx]
    ] apply {
        private _leg = acrex_relay_legs getOrDefault [_x, []];
        // [dBm, waiting, s since the answer]
        if ( _leg isEqualTo [] ) then { "none" } else { [round (_leg select 0), _leg select 2, round (diag_tickTime - (_leg select 3))] }
    };
    (mptest_trace get "requests") pushBack [
        round ((diag_tickTime - (mptest_trace get "zero")) * 1000), _rx, alive player, (getPosATL player) apply { round _x },
        _estimates, +(missionNamespace getVariable ["acrex_relay_rejected", []]), -1, -992
    ];
};

private _extHandler = addMissionEventHandler ["ExtensionCallback", {
    params ["_name", "", "_data"];
    private _radio = mptest_trace get "radio";
    if ( _name isNotEqualTo "ACRE_TR" || { !(_radio in _data) } || { "acrex_relay" in _data } ) exitWith {};
    private _answer = ((parseSimpleArray _data) param [1, []]) param [0, []];
    if ( !(_answer isEqualType []) || { count _answer < 2 } || { ((_answer select 0) find (_radio + "_")) != 0 } ) exitWith {};
    // shorter than a frame: never seen as running
    if !( mptest_trace get "asked" ) then { call mptest_traceRequest };
    mptest_trace set ["asked", false];
    private _requests = mptest_trace get "requests";
    private _request = _requests select (count _requests - 1);
    _request set [6, round ((diag_tickTime - (mptest_trace get "zero")) * 1000) - (_request select 0)];
    _request set [7, _answer select 1];
}];

private _handler = addMissionEventHandler ["EachFrame", {
    private _ms = round ((diag_tickTime - (mptest_trace get "zero")) * 1000);
    private _radio = mptest_trace get "radio";
    private _events = mptest_trace get "events";
    mptest_trace set ["frames", (mptest_trace get "frames") + 1];

    private _alive = alive player;
    if ( _alive isNotEqualTo (mptest_trace get "alive") ) then {
        mptest_trace set ["alive", _alive];
        _events pushBack [_ms, format ["%1 at %2", ["dead", "alive"] select _alive, (getPosATL player) apply { round _x }]];
    };
    private _rx = (([] call acre_api_fnc_getCurrentRadioList) select { ([_x] call acre_api_fnc_getBaseRadio) isEqualTo "ACRE_PRC152" }) param [0, ""];
    if ( _rx isNotEqualTo (mptest_trace get "rx") ) then {
        mptest_trace set ["rx", _rx];
        _events pushBack [_ms, format ["radio '%1'", _rx]];
    };

    // ACRE2 is waiting for the direct signal since this frame
    if ( !(mptest_trace get "asked") && { (missionNamespace getVariable [_radio + "_running_count", 0]) > 0 } ) then {
        mptest_trace set ["asked", true];
        call mptest_traceRequest;
    };

    // the relay addon's own requests for this pair
    private _states = mptest_trace get "legStates";
    private _legs = mptest_trace get "legs";
    {
        if ( "mptest_" in _x || { !(_radio in _x) && { _rx isEqualTo "" || { !(_rx in _x) } } } ) then { continue };
        _y params ["_legDbm", "_sent", "_waiting", "_answered"];
        private _zero = mptest_trace get "zero";
        // from before this run
        if ( _sent < _zero ) then { continue };
        // [time it was sent, its place in the list]
        (_states getOrDefault [_x, [-1, -1]]) params ["_lastSent", "_index"];
        if ( _sent != _lastSent ) then {
            if ( count _legs >= 80 ) then { continue };
            _index = _legs pushBack [round ((_sent - _zero) * 1000), -1, _x select [12], -992];
            _states set [_x, [_sent, _index]];
        };
        private _entry = _legs select _index;
        if ( !_waiting && { (_entry select 1) < 0 } ) then {
            _entry set [1, round ((_answered - _zero) * 1000)];
            _entry set [3, round _legDbm];
        };
    } forEach acrex_relay_legs;

    // what the player hears: [quality, dBm]
    private _quality = 0;
    private _dBm = -992;
    {
        {
            _x params ["_unit", "", "_signal"];
            if ( _unit isEqualTo (mptest_trace get "speaker") && { (_signal select 0) >= _quality } ) then {
                _quality = _signal select 0;
                _dBm = _signal select 1;
            };
        } forEach _x;
    } forEach (acre_sys_core_previousSortedParams select 1);
    private _relay = if ( _quality > 0 ) then { acrex_relay_lastRelayUse getOrDefault [_radio + ">" + _rx, ""] } else { "" };

    private _value = [_quality > 0, _relay];
    if ( _value isNotEqualTo (mptest_trace get "value") ) then {
        mptest_trace set ["value", _value];
        private _contacts = mptest_trace get "contacts";
        if ( count _contacts < 30 ) then { _contacts pushBack [_ms, _quality, round _dBm, _relay] };
    };

    // with the new radio: the first contact over the relay, and silence after it
    if ( (mptest_trace get "ready") >= 0 ) then {
        if ( (mptest_trace get "first") < 0 && { _quality > 0 } && { _relay isNotEqualTo "" } ) then { mptest_trace set ["first", _ms] };
        private _gap = mptest_trace get "gap";
        if ( (mptest_trace get "first") >= 0 && { _quality <= 0 } && { _gap < 0 } ) then { mptest_trace set ["gap", _ms] };
        if ( _gap >= 0 && { _quality > 0 } ) then {
            (mptest_trace get "gaps") pushBack [_gap, _ms - _gap];
            mptest_trace set ["gap", -1];
        };
    };
}];

if ( _running ) then {
    call _fnc_talk;
    uiSleep 5;
};

private _oldRadio = call _fnc_newRadio;
private _end = diag_tickTime + 45;
if ( _mode isEqualTo "respawn" ) then {
    private _old = player;
    _old allowDamage true;
    _old setDamage 1;
    waitUntil { (!isNull player && { player isNotEqualTo _old } && { alive player } && { acre_player isEqualTo player }) || { diag_tickTime > _end } };
    [str _ownId, netId player] call acre_sys_core_fnc_handleGetClientID;
} else {
    player removeItem _oldRadio;
    player addItem "ACRE_PRC152";
};
waitUntil { !((call _fnc_newRadio) in ["", _oldRadio]) || { diag_tickTime > _end } };

if ( _target isNotEqualTo [] ) then {
    player allowDamage false;
    player setVelocity [0, 0, 0];
    player setPosATL _target;
    "teleported" call _fnc_event;
};
// t0
waitUntil { (alive player && { ([call _fnc_newRadio] call acrex_relay_fnc_getAntennas) isNotEqualTo [] }) || { diag_tickTime > _end } };
isNil {
    "t0" call _fnc_event;
    mptest_trace set ["ready", round ((diag_tickTime - (mptest_trace get "zero")) * 1000)];
    mptest_trace set ["rejected", +(missionNamespace getVariable ["acrex_relay_rejected", []])];
    if !( _running ) then { call _fnc_talk };
};
private _unit = player;

uiSleep _seconds;

isNil {
    removeMissionEventHandler ["EachFrame", _handler];
    removeMissionEventHandler ["ExtensionCallback", _extHandler];
    private _ms = round ((diag_tickTime - (mptest_trace get "zero")) * 1000);
    if ( (mptest_trace get "gap") >= 0 ) then { (mptest_trace get "gaps") pushBack [mptest_trace get "gap", _ms - (mptest_trace get "gap")] };
    [str _speakerId, netId _speaker] call acre_sys_core_fnc_remoteStopSpeaking;
};

private _first = mptest_trace get "first";
private _ready = mptest_trace get "ready";
private _rx = mptest_trace get "rx";

// does the fast model find contact on both ways?
private _contact = [format ["acrex_relay_estimate_%1_%2", _radio, _relayId], format ["acrex_relay_estimate_%1_%2", _relayId, _rx]] findIf {
    private _dBm = (acrex_relay_legs getOrDefault [_x, [-992]]) select 0;
    _dBm == -992 || { ([_dBm, _rx] call acrex_relay_fnc_dbmToPx) <= 0 }
} == -1;

// everything in ms after t0
{ { _x set [0, (_x select 0) - _ready] } forEach (mptest_trace get _x) } forEach ["events", "requests", "contacts", "gaps", "legs"];
{ if ( (_x select 1) >= 0 ) then { _x set [1, (_x select 1) - _ready] } else { _x set [1, "open"] } } forEach (mptest_trace get "legs");
[
    [_first - _ready, -1] select (_first < 0),
    _contact && { alive player } && { player isEqualTo _unit },
    mptest_trace get "events",
    mptest_trace get "requests",
    mptest_trace get "legs",
    mptest_trace get "contacts",
    mptest_trace get "gaps",
    round ((mptest_trace get "frames") / (diag_tickTime - (mptest_trace get "zero"))),
    mptest_trace get "rejected"
]
