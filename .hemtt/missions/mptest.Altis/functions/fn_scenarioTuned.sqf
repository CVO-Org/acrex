/*
* Author: Zorn
* Simple and Tuned relays in the unattended two-player scenario (called by mptest_fnc_scenario on the server, uses its
* functions and variables, and the places of mptest_fnc_scenarioChain). Mode and channel are changed while both clients run:
* both have to hear the same. The results belong to R03 and begin with "2P tuned".
*
* Stages:
*   "before"  before client 2 joins: the large relay becomes Tuned, client 1 sets its first radio to another channel
*   "join"    client 2 has joined: it sees the same mode, channels and frequencies as client 1; the relay gets back to Simple
*   "main"    the medium relay between the players: Simple, Tuned on another channel, on theirs, channel changed during a
*             transmission by the one who transmits; then the same for the middle relay of a chain
*
* Arguments:
* Stage <STRING>
*
* Return Value:
* None
*
* Example:
* "main" call mptest_fnc_scenarioTuned
*
* Public: No
*/

#define TRANSMISSION 14
#define JOIN_CHANNEL 7
#define OTHER_CHANNEL 5
// the change is made about 5 s into a transmission; the other client may hear of it later (ms)
#define CHANGE_MIN 3000
#define CHANGE_MAX 9000

private _stage = _this;

// what each client knows: [mode, forwarded ranges, works, [[radio, channel, frequency], ...]]
private _fnc_status = {
    params ["_relay"];
    uiSleep 3;
    [_player1, _player2] apply { [_x, "relayStatus", [_relay]] call _fnc_ask }
};
private _fnc_radioOf = { // the first rack radio of a relay object
    params ["_relay"];
    ([_player1 call _fnc_relays, _relay call _fnc_idOf] call _fnc_relayOf) param [4, []] param [0, ""]
};

if ( _stage isEqualTo "before" ) exitWith {
    [relay_large, [["mode", "tuned"]]] call acrex_relay_fnc_updateRelay;
    mptest_tunedRadio = [relay_large] call _fnc_radioOf;
    [_player1, "channel", [mptest_tunedRadio, JOIN_CHANNEL]] call _fnc_ask;
};

if ( _stage isEqualTo "join" ) exitWith {
    private _status = [relay_large] call _fnc_status;
    (_status select 1) params [["_mode", ""], "", "", ["_radios", []]];
    ["R03", (_status select 0) isEqualTo (_status select 1) && { _mode isEqualTo "tuned" } && { _radios findIf { (_x select 0) == mptest_tunedRadio && { (_x select 1) == JOIN_CHANNEL } } != -1 },
        format ["tuned: late joiner knows mode, channels and frequencies | radio %1 on channel %2 before the join; [mode, forwards, works, [radio, channel, MHz]] client 1 %3, client 2 %4", mptest_tunedRadio, JOIN_CHANNEL, _status select 0, _status select 1]] call _fnc_check;
    [relay_large, [["mode", "simple"]]] call acrex_relay_fnc_updateRelay;
    [_player1, "channel", [mptest_tunedRadio, 1]] call _fnc_ask;
};

// ---------------------------------------------------------------- "main"
if ( mptest_chainPlaces isEqualTo [] ) exitWith {
    ["R03", "INFO", "2P tuned: not tested, no points out of direct range"] call mptest_fnc_log;
};
mptest_chainPlaces params ["_placeA", "", "_placeB"];
private _radio = [relay_medium] call _fnc_radioOf;
private _idMedium = relay_medium call _fnc_idOf;
private _channel = ([_player1, "channel", [_radio1]] call _fnc_ask) param [0, 1];

private _others = ((call acrex_relay_fnc_getRelays) select { _x get "active" && { (_x get "object") isNotEqualTo relay_medium } }) apply { _x get "object" };
{ [_x, false] call acrex_relay_fnc_setRelayActive } forEach _others;
[_player1, "rackPower", [_radio, 1]] call _fnc_ask;
[_player1, "teleport", [_placeA]] call _fnc_ask;
[_player2, "teleport", [_placeB]] call _fnc_ask;
uiSleep 5;

private _fnc_setChannel = { [_player1, "channel", [_radio, _this]] call _fnc_ask; uiSleep 3 };
// per direction [quality, relays used, first audible ms, gaps [ms, length]]
private _fnc_ways = {
    uiSleep 3;
    private _answers = [[_player1, _player2, 6] call _fnc_transmit, [_player2, _player1, 6] call _fnc_transmit];
    _answers apply { [_x select 1, _x select 3, _x select 0, _x select 14] }
};
private _fnc_silent = { _this findIf { (_x select 0) > 0 } == -1 };
private _fnc_over = { // both directions over this relay, alone or in a chain
    params ["_ways", "_id"];
    _ways findIf {
        _x params ["_quality", "_used"];
        _quality <= 0 || { !(_id in ([[_used], _used] select (_used isEqualType []))) }
    } == -1
};
// the one who transmits changes the channel during the transmission, per direction
private _fnc_during = {
    params ["_text"];
    {
        _x params ["_from", "_to", "_own", "_name"];
        _channel call _fnc_setChannel;
        private _key = [_to, "listen", [_from call _fnc_speakerId, _from, _own, TRANSMISSION]] call _fnc_send;
        uiSleep 5;
        [_from, "channel", [_radio, OTHER_CHANNEL]] call _fnc_send;
        ([_key, TRANSMISSION + 20] call _fnc_answer) params [["_first", -1], ["_best", 0], ["_last", -1]];
        ["R03", _first >= 0 && { _first < CHANGE_MIN } && { _last > CHANGE_MIN } && { _last < CHANGE_MAX }, format ["tuned: %1 set to another channel about 5 s into a transmission, %2 | audible from %3 to %4 ms of %5, best quality %6",
            _text, _name, _first, _last, TRANSMISSION * 1000, _best]] call _fnc_check;

        // and back, while the next one runs
        _key = [_to, "listen", [_from call _fnc_speakerId, _from, _own, TRANSMISSION]] call _fnc_send;
        uiSleep 5;
        [_from, "channel", [_radio, _channel]] call _fnc_send;
        ([_key, TRANSMISSION + 20] call _fnc_answer) params [["_first", -1], ["_best", 0], ["_last", -1]];
        ["R03", _first > CHANGE_MIN && { _first < CHANGE_MAX } && { _last > _first }, format ["tuned: %1 set to the channel about 5 s into a transmission, %2 | audible from %3 to %4 ms of %5, best quality %6",
            _text, _name, _first, _last, TRANSMISSION * 1000, _best]] call _fnc_check;
    } forEach [[_player1, _player2, _radio1, "1->2"], [_player2, _player1, _radio2, "2->1"]];
};

OTHER_CHANNEL call _fnc_setChannel;
private _ways = call _fnc_ways;
["R03", [_ways, _idMedium] call _fnc_over, format ["tuned: a Simple relay forwards, whatever its radio is set to | relay radio on channel %1, players on %2; relay %3, per direction [quality, relays, first audible ms, gaps] %4", OTHER_CHANNEL, _channel, _idMedium, _ways]] call _fnc_check;

[relay_medium, [["mode", "tuned"]]] call acrex_relay_fnc_updateRelay;
_ways = call _fnc_ways;
["R03", _ways call _fnc_silent, format ["tuned: on another channel, silent in both directions | per direction %1", _ways]] call _fnc_check;

_channel call _fnc_setChannel;
_ways = call _fnc_ways;
private _status = [relay_medium] call _fnc_status;
["R03", [_ways, _idMedium] call _fnc_over && { (_status select 0) isEqualTo (_status select 1) }, format ["tuned: on the players' channel, both directions | per direction %1; [mode, forwards, works, radios] client 1 %2, client 2 %3", _ways, _status select 0, _status select 1]] call _fnc_check;
["the relay"] call _fnc_during;

// ---------------------------------------------------------------- a chain: its middle relay gets the radio of the medium one
[relay_medium, [["mode", "simple"]]] call acrex_relay_fnc_updateRelay;
"masts" call mptest_fnc_scenarioChain;
private _idMiddle = mptest_chainIds select 1;
private _terminal = (((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo relay_medium }) select 0) getOrDefault ["rackObject", objNull];
[mptest_chainMasts select 1, [["mode", "tuned"], ["rackObject", _terminal], ["powerFactor", 0.25]]] call acrex_relay_fnc_updateRelay;
if ( mptest_chainNeeded ) then {
    _channel call _fnc_setChannel;
    _ways = call _fnc_ways;
    ["R03", [_ways, _idMiddle] call _fnc_over, format ["tuned: chain of Simple relays with a Tuned one in the middle, on the players' channel | relays %1, per direction %2", mptest_chainIds, _ways]] call _fnc_check;
    OTHER_CHANNEL call _fnc_setChannel;
    _ways = call _fnc_ways;
    ["R03", _ways call _fnc_silent, format ["tuned: chain, the middle relay on another channel, silent in both directions | per direction %1", _ways]] call _fnc_check;
    ["the middle relay of a chain"] call _fnc_during;
} else {
    ["R03", "INFO", "2P tuned: chain | condition not met, not tested: the others have contact without the middle relay"] call mptest_fnc_log;
};

_channel call _fnc_setChannel;
{ [_x] call acrex_relay_fnc_removeRelay; deleteVehicle _x } forEach mptest_chainMasts;
mptest_chainMasts = [];
{ [_x, true] call acrex_relay_fnc_setRelayActive } forEach (_others + mptest_chainOthers);
