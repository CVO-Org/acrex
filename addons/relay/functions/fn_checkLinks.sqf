#include "..\script_component.hpp"

/*
* Author: Zorn
* Keeps this client's map of which relay reaches which up to date (every LINK_CHECK_INTERVAL s): compares the relays with
* the last time and queues the links that are missing or belong to an old state; acrex_relay_fnc_sendLinks asks for them.
*   - relay added, moved or turned, other antenna: the links from and to this relay
*   - other power, also because another of its radios forwards now: the links from this relay
*   - radio set to another frequency (mode "tuned"), or other mode: the links on frequencies it didn't forward before
*   - relay switched off, destroyed or without its radio or ground spike, or not on this frequency any more: nothing, its links stay for when it's back
*   - other signal model: all links
*   - no contact: again every LINK_RETRY seconds, in case an answer was wrong or got lost
* In a Radio Station Rack each kind of radio has its own internal antenna, so a place belongs to a relay and a kind of radio. Another
* radio of the same kind changes nothing.
* A relay that moves, or whose antenna changes, is looked at again once it's at rest (LINK_REST): not every second while a
* relay case is carried or a vehicle drives. Until then its old links count, or none when it's somewhere else.
* A link belongs to one frequency. The map has those of the player's own radios and those somebody asked for
* (acrex_relay_fnc_requestLinks), not every frequency there is.
* Each client has its own map: a dedicated server can't calculate signals, ACRE2 loads neither the terrain nor the antennas
* there. An old value counts until the new one is there.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call acrex_relay_fnc_checkLinks
*
* Public: No
*/

private _fnc_reset = {
    GVAR(links) = createHashMap;
    GVAR(linkRevision) = GVAR(linkRevision) + 1;
    GVAR(linkForwards) = [];
    GVAR(linkQueue) = [];
    GVAR(linkRejected) = [];
    GVAR(linkOpen) = [];
};

if !(CHAINS_ON) exitWith {
    if (count GVAR(linkFrequencies) > 0) then {
        GVAR(linkFrequencies) = createHashMap;
        GVAR(linkPlaces) = createHashMap;
        GVAR(linkMoving) = createHashMap;
        call _fnc_reset;
    };
};

// before that ACRE2's extension would calculate without terrain, and the values would stay
if !(missionNamespace getVariable ["ACRE_MAP_LOADED", false] && { missionNamespace getVariable ["ACRE_DATA_SYNCED", false] }) exitWith {};

private _now = diag_tickTime;
private _settings = [acre_sys_signal_signalModel, acre_sys_signal_terrainScaling, acre_sys_signal_omnidirectionalRadios];
if (GVAR(linkSettings) isNotEqualTo _settings) then {
    GVAR(linkSettings) = _settings;
    call _fnc_reset;
};

// the frequencies of the player's own radios, so the links are there before the first call
{
    private _channel = [_x, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
    if (isNil "_channel") then { continue };
    private _frequency = _channel getVariable ["frequencyRX", 0];
    if (_frequency > 0 && { _frequency <= LINK_PREPARE_MAX }) then { GVAR(linkFrequencies) set [_frequency, _now] };
} forEach ([] call acre_api_fnc_getCurrentRadioList);

private _unused = (keys GVAR(linkFrequencies)) select { _now - (GVAR(linkFrequencies) get _x) > LINK_KEEP };
if (_unused isNotEqualTo []) then {
    { GVAR(linkFrequencies) deleteAt _x } forEach _unused;
    { GVAR(links) deleteAt _x } forEach ((keys GVAR(links)) select { (_x select 2) in _unused });
};

private _frequencies = keys GVAR(linkFrequencies);
_frequencies sort true;

private _relays = call FUNC(getRelays);
private _ids = _relays apply { _x get "id" };

private _fnc_linksOf = { // [relay ID] -> its keys in the map
    params ["_id"];
    (keys GVAR(links)) select { (_x select 0) == _id || { (_x select 1) == _id } }
};
// removed relays
{
    GVAR(linkPlaces) deleteAt _x;
    GVAR(linkMoving) deleteAt _x;
    { GVAR(links) deleteAt _x } forEach ([_x select 0] call _fnc_linksOf);
    GVAR(linkRevision) = GVAR(linkRevision) + 1;
} forEach ((keys GVAR(linkPlaces)) select { !((_x select 0) in _ids) });

// what the relays are like now
private _changed = false;
private _forwards = [];
private _moving = [];
{
    private _relay = _x;
    private _id = _relay get "id";
    private _rackObject = _relay getOrDefault ["rackObject", objNull];
    private _isRack = IS_RACK(_relay,_rackObject);

    private _radios = _frequencies apply {
        private _radio = [_relay, _x, "", ""] call FUNC(getForwardRadio);
        if (isNil "_radio") then { [] } else {
            private _kind = "";
            if (_isRack) then { _kind = [_radio] call EFUNC(racks,getRadioClass) };
            [_radio, [_relay, _radio] call FUNC(getRelayPower), [_id, _kind]]
        }
    };
    // off: not looked at, so nothing has changed when it's back as it was
    if (_radios findIf { _x isNotEqualTo [] } == -1) then { continue };
    _forwards pushBack [_id, _radios];

    // the places its radios send from: one, or one for each kind of radio in a rack
    private _places = [];
    { if (_x isNotEqualTo []) then { _places pushBackUnique (_x select 2) } } forEach _radios;
    {
        private _key = _x;
        // the frequencies it forwards from this place, and one of the radios
        private _served = [];
        private _radio = "";
        { if (_x isNotEqualTo [] && { (_x select 2) isEqualTo _key }) then { _served pushBack (_frequencies select _forEachIndex); _radio = _x select 0 } } forEach _radios;

        ([_relay, _radio] call FUNC(getRelayAntenna)) params ["_pos", "_dir", "_antenna"];
        private _place = GVAR(linkPlaces) getOrDefault [_key, []];
        if (_place isNotEqualTo []) then {
            _place params ["_oldPos", "_oldDir", "_oldAntenna"];
            private _moved = _oldPos distance _pos;
            private _same = _antenna isEqualTo _oldAntenna && { _moved <= LEG_MOVED && { _oldDir vectorCos _dir >= LEG_TURNED } };
            private _seen = GVAR(linkMoving) getOrDefault [_key, []];
            if (_same && { _seen isEqualTo [] }) then { continue };

            _seen params [["_seenPos", _pos], ["_seenDir", _dir], ["_seenAntenna", ""], ["_seenTime", -1e6], ["_dropped", false]];
            private _due = _now - _seenTime > LINK_CHECK_INTERVAL / 2;
            private _atRest = _due && { _seenAntenna isEqualTo _antenna && { _seenPos distance _pos <= LINK_REST && { _seenDir vectorCos _dir >= LEG_TURNED } } };
            if (!_atRest) then {
                _moving pushBack _key;
                // somewhere else by now, the old links say nothing
                if (!_dropped && { _antenna isNotEqualTo _oldAntenna || { _moved > LEG_MAX_MOVE } }) then {
                    _dropped = true;
                    { GVAR(links) set [_x, [SIGNAL_NONE, [], false, _now]] } forEach (([_id] call _fnc_linksOf) select { (_x select 2) in _served });
                    GVAR(linkRevision) = GVAR(linkRevision) + 1;
                };
                if (_due) then { _seen = [_pos, _dir, _antenna, _now] } else { _seen = _seen select [0, 4] };
                GVAR(linkMoving) set [_key, _seen + [_dropped]];
                continue;
            };
            GVAR(linkMoving) deleteAt _key;
            _changed = true;
            if (_same && { !_dropped }) then { continue };
        };
        GVAR(linkPlaceCount) = GVAR(linkPlaceCount) + 1;
        GVAR(linkPlaces) set [_key, [_pos, _dir, _antenna, GVAR(linkPlaceCount)]];
        _changed = true;
    } forEach _places;
} forEach _relays;

// links without contact get another try: an answer may have been wrong
if (_now - GVAR(linkRetried) > LINK_RETRY / 10) then {
    GVAR(linkRetried) = _now;
    {
        _y params ["_dBm", "", ["_rejected", false], ["_time", 0]];
        if (!_rejected && { _dBm < LEG_DEAD && { _now - _time > LINK_RETRY } }) then { _y set [4, true]; _changed = true };
    } forEach GVAR(links);
};

private _state = [_frequencies, _forwards];
if (!_changed && { _state isEqualTo GVAR(linkForwards) }) exitWith {};
GVAR(linkForwards) = _state;

// queue every link that isn't there for this state; the links from one relay together, ACRE2's multipath model looks for
// hills again for each new transmitter position. The frequency needed last comes first: a call may be waiting for it
private _order = _frequencies apply { [GVAR(linkFrequencies) get _x, _x] };
_order sort false;
private _open = [];     // requests on their way that are still wanted
GVAR(linkQueue) = [];
GVAR(linkRejected) = [];
private _firstStage = STAGE_REAL;
if (acre_sys_signal_signalModel == MULTIPATH_MODEL) then { _firstStage = STAGE_ESTIMATE };
{
    private _frequency = _x select 1;
    private _index = _frequencies find _frequency;
    private _members = _forwards select { ((_x select 1) select _index) isNotEqualTo [] };
    {
        _x params ["_from", "_radios"];
        private _power = (_radios select _index) select 1;
        private _keyFrom = (_radios select _index) select 2;
        private _placeFrom = [_keyFrom, (GVAR(linkPlaces) get _keyFrom) select 3];
        {
            private _to = _x select 0;
            if (_to == _from) then { continue };
            private _keyTo = ((_x select 1) select _index) select 2;
            private _key = [_from, _to, _frequency];
            // looked at once it's at rest; a link that was never calculated counts as none until then
            if (_keyFrom in _moving || { _keyTo in _moving }) then {
                if !(_key in GVAR(links)) then {
                    GVAR(links) set [_key, [SIGNAL_NONE, [], false, _now]];
                    GVAR(linkRevision) = GVAR(linkRevision) + 1;
                };
                continue
            };
            private _signature = [_settings, _placeFrom, [_keyTo, (GVAR(linkPlaces) get _keyTo) select 3], _power];
            private _sent = GVAR(linkOpen) findIf { (_x select 1) isEqualTo _key && { (_x select 3) isEqualTo _signature } };
            if (_sent > -1) then { _open pushBack (GVAR(linkOpen) select _sent); continue };

            (GVAR(links) getOrDefault [_key, [SIGNAL_PENDING, [], false]]) params ["", "_oldSignature", "_rejected", "", ["_again", false]];
            if (_oldSignature isEqualTo _signature) then {
                if (_rejected || _again) then { GVAR(linkRejected) pushBack [_key, STAGE_REJECTED, _signature] };
                continue
            };
            GVAR(linkQueue) pushBack [_key, _firstStage, _signature];
        } forEach _members;
    } forEach _members;
} forEach _order;
GVAR(linkOpen) = _open;
