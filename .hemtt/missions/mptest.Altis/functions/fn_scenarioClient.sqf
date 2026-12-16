/*
* Author: Zorn
* One step of the two-player scenario on a client (scheduled, called by mptest_fnc_scenario on the server).
* Sends the result back to the server as the missionNamespace variable named in argument 0.
*
* TeamSpeak is replaced: "ready" gives ACRE2 a made-up client ID, and "listen" raises the events the ACRE2 plugin
* raises when someone else keys a radio (remoteStartSpeaking / remoteStopSpeaking). From there on ACRE2 runs as in a
* real round. What it would hand to the plugin (signal quality per frame) is read from acre_sys_core_previousSortedParams.
* Nothing is audible.
*
* Arguments:
* 0: Name of the answer variable <STRING>
* 1: Action: "ready", "relays", "chainMap", "chainLinks", "teleport", "farPair", "pathTime", "idle", "movePath", "switchRelay", "rackPower", "channel", "relayStatus", "destroy", "delete", "place", "listen", "tasks", "answerTask", "showTask", "voice", "radio", "respawn", "respawnListen", "zeusTags", "relayCase", "racks", "bubble" <STRING>
* 2: Arguments of the action <ARRAY>
*
* Return Value:
* None
*
* Example:
* ["mptest_answer_1", "relays", []] remoteExec ["mptest_fnc_scenarioClient", _unit];
*
* Public: No
*/

params [ ["_key", "", [""]], ["_action", "", [""]], ["_arguments", [], [[]]] ];

if ( !hasInterface || { !canSuspend } ) exitWith {};

private _fnc_waitFor = {
    params ["_condition", "_timeout"];
    private _end = diag_tickTime + _timeout;
    waitUntil { uiSleep 0.25; (call _condition) || { diag_tickTime > _end } };
    call _condition
};

// a moved player must not die on the way: no damage and no speed. The end of this function switches damage on again
private _fnc_protect = {
    player allowDamage false;
    player setVelocity [0, 0, 0];
};

private _result = switch ( _action ) do {

    // ACRE2 running, start checks done: [core running, checks done, PRC-152 ID, joined in progress, fps]
    case "ready": {
        _arguments params ["_speakerId"];
        [{ !isNull player && { !isNil "acre_player" } && { !isNull acre_player } }, 60] call _fnc_waitFor;
        [str _speakerId, netId player] call acre_sys_core_fnc_handleGetClientID;

        private _core = [{ missionNamespace getVariable ["ACRE_CORE_INIT", false] }, 60] call _fnc_waitFor;
        private _checks = [{ missionNamespace getVariable ["mptest_checksDone", false] }, 210] call _fnc_waitFor;
        private _radios = ([] call acre_api_fnc_getCurrentRadioList) select { ([_x] call acre_api_fnc_getBaseRadio) isEqualTo "ACRE_PRC152" };
        acrex_relay_trackRelayUse = true;

        [_core, _checks, _radios param [0, ""], didJIP, round diag_fps]
    };

    // the relay list as this client sees it
    case "relays": {
        // the radios of a relay are cached for a second
        uiSleep 1.2;
        [ (call acrex_relay_fnc_getRelays) apply {
            private _object = _x get "object";
            private _radios = [_x] call mptest_fnc_rackRadios;
            [
                _x get "id",
                typeOf _object,
                _x get "active",
                alive _object,
                _radios,
                _radios apply { private _state = [_x, "getOnOffState"] call acre_sys_data_fnc_dataEvent; if ( isNil "_state" ) then { -1 } else { _state } },
                !isNull (_x getOrDefault ["rackObject", objNull]),
                [_x, "", ""] call acrex_relay_fnc_isRelayUsable
            ]
        } ]
    };

    // how long this client's map of the relays took after joining: see mptest_fnc_chainWatch
    case "chainMap": { [missionNamespace getVariable ["mptest_chainMap", []]] };
    // the ways of the chain test that don't need its middle relay: see there
    case "chainLinks": { _arguments call mptest_fnc_chainLinks };

    // the player tasks as the game shows them here: [[test id, state of the task, answers in its text], ...]
    case "tasks": {
        [ (keys (missionNamespace getVariable ["mptest_tasks", createHashMap])) apply {
            private _state = (missionNamespace getVariable ["mptest_taskState", createHashMap]) getOrDefault [_x, [[], []]];
            [_x, toUpper taskState (mptest_tasks get _x), (_state select 1) apply { [_x select 1, _x select 2] }]
        } ]
    };

    // like a click on an answer in the text of a task. FAIL goes straight to the server, so it isn't a mark in the report
    case "answerTask": {
        _arguments params ["_id", "_code"];
        if ( _code isEqualTo "broken" ) then {
            ["answer", _id, [call mptest_fnc_machineId, name player, "FAIL", "STR_mptest_ui_broken"]] remoteExecCall ["mptest_fnc_taskReport", 2];
        } else {
            [_id, _code] call mptest_fnc_taskAnswer;
        };
        [true]
    };

    // opens the map on a task ("" for the list), or on the same text in the diary
    case "showTask": {
        _arguments params ["_id", "_inDiary"];
        openMap true;
        uiSleep 1;
        call {
            if ( _inDiary ) exitWith { player selectDiarySubject "mptest_tasks:Record0" };
            processDiaryLink createDiaryLink ["Tasks", mptest_tasks getOrDefault [_id, player], ""];
        };
        uiSleep 1;
        [visibleMap]
    };

    case "teleport": {
        _arguments params ["_position"];
        call _fnc_protect;
        player setPosATL _position;
        uiSleep 2;
        player setVelocity [0, 0, 0];
        [getPosATL player]
    };

    // two of the points that only reach each other over the relay, by ACRE2's own signal calculation for this player's
    // PRC-152: [position A ATL, position B ATL, direct dBm, dBm A -> relay, dBm relay -> B, limit in dBm, pairs calculated], [] if none
    case "farPair": {
        _arguments params ["_object", "_points", "_radio"];
        private _relay = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _object } param [0, createHashMap];
        ([_relay] call acrex_relay_fnc_getRelayAntenna) params ["_relayPos", "_relayDir", "_relayAntenna"];
        (([_radio] call acrex_relay_fnc_getAntennas) select 0) params ["_antenna", "", "_antennaPos", "_dir"];
        private _height = (_antennaPos select 2) - (getPosASL player select 2);
        private _limit = ([_radio] call acrex_relay_fnc_getSensitivity) select 0;

        // ground points -> where the antenna would be
        private _ends = _points apply { [_x select 0, _x select 1, (getTerrainHeightASL _x) + _height] };

        // dBm of one path, 0 when no answer came. One at a time and asked only once: the extension has one queue for
        // everything, long distances take seconds, and the transmissions measured afterwards would wait behind them
        private _fnc_calculate = {
            params ["_id", "_from", "_fromAntenna", "_to", "_toAntenna"];
            private _asked = diag_tickTime;
            isNil { [_id, _from, _dir, _fromAntenna, _to, _dir, _toAntenna, 60, 5000] call acrex_relay_fnc_calcLeg };
            private _done = [{ private _leg = acrex_relay_legs getOrDefault [_id, [0, 0, true, -1]]; !(_leg select 2) && { (_leg select 3) > 0 } }, 30] call _fnc_waitFor;
            private _leg = acrex_relay_legs get _id;
            if ( _done ) then { _times pushBack round (((_leg select 3) - _asked) * 1000) };
            [0, _leg select 0] select _done
        };

        // pairs behind terrain, the farthest first
        private _pairs = [];
        {
            private _a = _x;
            private _from = _forEachIndex;
            {
                private _distance = _a distance2D _x;
                if ( _distance >= 2500 && { terrainIntersectASL [_a vectorAdd [0, 0, 3], _x vectorAdd [0, 0, 3]] } ) then {
                    _pairs pushBack [_distance, _from, _from + 1 + _forEachIndex];
                };
            } forEach (_ends select [_from + 1]);
        } forEach _ends;
        _pairs sort false;
        private _step = ceil (count _pairs / 60) max 1;
        private _tested = [];
        for "_i" from 0 to (count _pairs - 1) step _step do { _tested pushBack (_pairs select _i) };

        // the first pair that is clearly silent directly and clearly audible over the relay
        private _best = [];
        private _log = [];
        private _slow = [];
        private _end = diag_tickTime + 150;
        {
            if ( diag_tickTime > _end ) exitWith {};
            _x params ["", "_a", "_b"];
            private _times = [];
            private _direct = [format ["mptest_direct_%1_%2", _a, _b], _ends select _a, _antenna, _ends select _b, _antenna] call _fnc_calculate;
            // the way back can be 20 dB stronger, and the players don't stand exactly like this: far below the limit both ways
            if ( _direct <= _limit - 25 ) then {
                _direct = _direct max ([format ["mptest_back_%1_%2", _a, _b], _ends select _b, _antenna, _ends select _a, _antenna] call _fnc_calculate);
            };
            if ( _direct > _limit - 25 ) then { _log pushBack [_direct, _times]; continue };
            private _in = [format ["mptest_in_%1_%2", _a, _b], _ends select _a, _antenna, _relayPos, _relayAntenna] call _fnc_calculate;
            private _out = [format ["mptest_out_%1_%2", _a, _b], _relayPos, _relayAntenna, _ends select _b, _antenna] call _fnc_calculate;
            _log pushBack [_direct, _in, _out, _times];
            if ( _in >= 0 || { _out >= 0 } || { (_in min _out) < _limit + 15 } ) then { continue };
            _best = [_points select _a select [0, 2], _points select _b select [0, 2], _direct, _in, _out, _limit, count _log, _times];
            // ACRE2 needs seconds for some paths: those points have their own check, the others need quick ones
            if ( selectMax _times < 700 ) then { _slow = []; break };
            if ( _slow isEqualTo [] ) then { _slow = _best };
            _best = [];
        } forEach _tested;

        ["R03", "INFO", format ["2P far pair | %1 points, %2 pairs, limit %3 dBm, calculated in %4 s: [direct (the stronger way), to the relay, from the relay, ms each took] %5", count _points, count _pairs, _limit, round (diag_tickTime - _end + 150), _log]] call mptest_fnc_log;
        if ( _best isEqualTo [] ) then { _best = _slow };
        if ( _best isNotEqualTo [] ) then { { (_best select _x) pushBack 0 } forEach [0, 1] };
        _best
    };

    // how long ACRE2 takes for the same three paths (A -> B, A -> relay, relay -> B) at this point of the session:
    // [[dBm, ms], ...], ms -1 without an answer within 60 s
    case "pathTime": {
        _arguments params ["_object", "_radio", "_a", "_b"];
        private _relay = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _object } param [0, createHashMap];
        ([_relay] call acrex_relay_fnc_getRelayAntenna) params ["_relayPos", "_relayDir", "_relayAntenna"];
        (([_radio] call acrex_relay_fnc_getAntennas) select 0) params ["_antenna"];
        private _ends = [_a, _b] apply { [_x select 0, _x select 1, (getTerrainHeightASL _x) + 1.5] };
        [ ([
            [_ends select 0, _antenna, _ends select 1, _antenna],
            [_ends select 0, _antenna, _relayPos, _relayAntenna],
            [_relayPos, _relayAntenna, _ends select 1, _antenna]
        ] apply {
            _x params ["_from", "_fromAntenna", "_to", "_toAntenna"];
            // a new ID each time, so an old value is never taken for the answer
            private _id = format ["mptest_time_%1", diag_frameNo];
            private _asked = diag_tickTime;
            isNil { [_id, _from, _relayDir, _fromAntenna, _to, _relayDir, _toAntenna, 60, 5000] call acrex_relay_fnc_calcLeg };
            private _done = [{ !((acrex_relay_legs getOrDefault [_id, [0, 0, true]]) select 2) }, 60] call _fnc_waitFor;
            private _leg = acrex_relay_legs getOrDefault [_id, [0, 0, true, -1]];
            uiSleep 0.1;
            [_leg select 0, [-1, round (((_leg select 3) - _asked) * 1000)] select _done]
        }) ]
    };

    // wait until ACRE2's extension has nothing left to calculate: [empty, seconds waited, ms of each test request].
    // It has one queue and doesn't tell its length, so a very short path is asked for until the answer comes at once twice
    case "idle": {
        _arguments params ["_timeout"];
        private _start = diag_tickTime;
        private _pos = getPosASL player vectorAdd [0, 0, 2];
        private _times = [];
        private _quick = 0;
        waitUntil {
            private _id = format ["mptest_idle_%1", diag_frameNo];
            private _asked = diag_tickTime;
            isNil { [_id, _pos, [0, 1, 0], "ACRE_120CM_VHF_TNC", _pos vectorAdd [10, 0, 0], [0, 1, 0], "ACRE_120CM_VHF_TNC", 60, 5000] call acrex_relay_fnc_calcLeg };
            waitUntil { !((acrex_relay_legs getOrDefault [_id, [0, 0, true]]) select 2) || { diag_tickTime - _start > _timeout } };
            private _ms = round ((diag_tickTime - _asked) * 1000);
            _times pushBack _ms;
            _quick = [0, _quick + 1] select (_ms < 150);
            uiSleep 0.5;
            _quick >= 2 || { diag_tickTime - _start > _timeout }
        };
        [_quick >= 2, round (diag_tickTime - _start), _times]
    };

    // a straight way from a point on which the relay always reaches the receiver: [end ATL, weakest dBm, limit in dBm, [[bearing, weakest dBm], ...]]
    case "movePath": {
        _arguments params ["_object", "_radio", "_from", "_length"];
        private _relay = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _object } param [0, createHashMap];
        ([_relay] call acrex_relay_fnc_getRelayAntenna) params ["_relayPos", "_relayDir", "_relayAntenna"];
        (([_radio] call acrex_relay_fnc_getAntennas) select 0) params ["_antenna"];
        private _limit = ([_radio] call acrex_relay_fnc_getSensitivity) select 0;
        private _best = [[], -1000, _limit];
        private _log = [];
        for "_bearing" from 0 to 315 step 45 do {
            private _points = [];
            for "_i" from 0 to 8 do { _points pushBack (_from getPos [_length * _i / 8, _bearing]) };
            if ( _points findIf { surfaceIsWater _x } != -1 ) then { continue };
            private _weakest = 0;
            {
                private _id = format ["mptest_move_%1_%2", _bearing, _forEachIndex];
                private _to = [_x select 0, _x select 1, (getTerrainHeightASL _x) + 1.5];
                isNil { [_id, _relayPos, _relayDir, _relayAntenna, _to, _relayDir, _antenna, 60, 5000] call acrex_relay_fnc_calcLeg };
                private _end = diag_tickTime + 10;
                waitUntil { !((acrex_relay_legs getOrDefault [_id, [0, 0, true]]) select 2) || { diag_tickTime > _end } };
                _weakest = _weakest min ([(acrex_relay_legs get _id) select 0, -1000] select ((acrex_relay_legs get _id) select 2));
                if ( _weakest < _limit ) then { break };
            } forEach _points;
            _log pushBack [_bearing, _weakest];
            if ( _weakest > (_best select 1) ) then { _best = [_points select 8, _weakest, _limit] };
            if ( _weakest > _limit + 30 ) then { break };
        };
        _best + [_log]
    };

    // the on/off switch for scripts (players use the rack radio, see rackPower)
    case "switchRelay": {
        _arguments params ["_relay", "_active"];
        [_relay, _active] call acrex_relay_fnc_setRelayActive;
        [true]
    };

    // the power switch of a rack radio: [radio ID, 0 / 1]
    case "rackPower": {
        _arguments params ["_radio", "_state"];
        [_radio, "setOnOffState", _state] call acre_sys_data_fnc_dataEvent;
        [true]
    };

    // a radio's channel, set first when one is given: [radio ID, channel] -> [channel]
    case "channel": {
        _arguments params ["_radio", ["_channel", -1]];
        if ( _channel > 0 ) then { [_radio, _channel] call acre_api_fnc_setRadioChannel };
        [[_radio] call acre_api_fnc_getRadioChannel]
    };

    // what this client knows about a relay object: [mode, forwarded ranges, works, [[rack radio, channel, frequency], ...]]
    case "relayStatus": {
        _arguments params ["_object"];
        // the radios of a relay are cached for a second
        uiSleep 1.2;
        private _status = [_object] call acrex_relay_fnc_getRelayStatus;
        [_status getOrDefault ["mode", ""], _status getOrDefault ["forwards", []], _status getOrDefault ["works", false], (_status getOrDefault ["radios", []]) apply {
            [_x, [_x] call acre_api_fnc_getRadioChannel, ([_x, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable ["frequencyTX", -1]]
        }]
    };

    // ACRE2's voice volume: 0.1 whisper, 0.7 normal, 1.3 shout. The addon publishes it once a second
    case "voice": {
        _arguments params ["_volume"];
        [_volume] call acre_api_fnc_setSelectableVoiceCurve;
        uiSleep 2;
        [player getVariable ["acrex_babel_feedback_voiceScale", -1]]
    };

    // this player's PRC-152 after a respawn: the new unit gets new radios [ID]
    case "radio": {
        _arguments params ["_speakerId"];
        [{ !isNull player && { alive player } && { !isNil "acre_player" } && { acre_player isEqualTo player } }, 20] call _fnc_waitFor;
        [str _speakerId, netId player] call acre_sys_core_fnc_handleGetClientID;
        private _radios = [];
        [{
            _radios = ([] call acre_api_fnc_getCurrentRadioList) select { ([_x] call acre_api_fnc_getBaseRadio) isEqualTo "ACRE_PRC152" };
            _radios isNotEqualTo []
        }, 15] call _fnc_waitFor;
        [_radios param [0, ""]]
    };

    // die and come back: [new unit]
    case "respawn": {
        private _old = player;
        _old allowDamage true;
        _old setDamage 1;
        [{ !isNull player && { player isNotEqualTo _old } && { alive player } }, 45] call _fnc_waitFor;
        uiSleep 3;
        [[player, objNull] select (player isEqualTo _old)]
    };

    // a run of the respawn check: see there
    case "respawnListen": { _arguments call mptest_fnc_respawnListen };

    // a step for the language tags of the Zeus view: see there
    case "zeusTags": { _arguments call mptest_fnc_zeusTags };

    // a step with a portable relay case: see there
    case "relayCase": { _arguments call mptest_fnc_caseAct };

    // a step at a Radio Station Rack: see there
    case "racks": { _arguments call mptest_fnc_racksAct };

    // someone in front of the player speaks Russian: [their voice volume as known here, size of the speech bubble or -1, distance]
    // the player speaks the given languages; the speaker talks on for _hold seconds, for a picture
    case "bubble": {
        _arguments params ["_speaker", ["_languages", ["en"]], ["_hold", 0]];
        _languages call acre_api_fnc_babelSetSpokenLanguages;
        player setDir (player getDir _speaker);
        _speaker setVariable ["acre_sys_core_languageId", ["ru"] call acre_api_fnc_babelGetLanguageId];
        ["acre_remoteStartedSpeaking", [_speaker, 0, ""]] call CBA_fnc_localEvent;
        uiSleep 2;
        private _icons = call acrex_babel_feedback_fnc_getIcons;
        private _size = if ( _icons isEqualTo [] ) then { -1 } else { ((_icons select -1) select 2) select 3 };
        uiSleep _hold;
        ["acre_remoteStoppedSpeaking", [_speaker]] call CBA_fnc_localEvent;
        [_speaker getVariable ["acrex_babel_feedback_voiceScale", -1], _size, player distance _speaker]
    };

    case "destroy": {
        _arguments params ["_object"];
        _object setDamage 1;
        [true]
    };

    case "delete": {
        _arguments params ["_object"];
        deleteVehicle _object;
        [true]
    };

    // Zeus creates objects on the machine of the game master: so does this
    case "place": {
        _arguments params ["_class", "_position"];
        private _object = createVehicle [_class, _position, [], 0, "CAN_COLLIDE"];
        _object setPosATL _position;
        [_object]
    };

    // someone transmits for some seconds, this client receives - standing, or moving from one point to another
    // [first audible ms or -1, best quality, last audible ms, relay used, ms at which the watched tower was dead or -1, fps, first changes [[ms, quality, dBm, relay], ...],
    //  first ms over a relay or -1, last ms over a relay or -1, last value before the tower died, values after it,
    //  [[radio, direct signal, with relays], ...] in the last frame, [most open requests of the relay addon, longest one in ms], best quality after the first second,
    //  silent gaps after the first contact over a relay [[ms, length in ms], ...], ACRE2's requests for the direct signal [[ms, length in ms, dBm], ...] (-1: still running at the end),
    //  the relay addon's quick estimate of the direct signal (moving: only meanwhile): [frames: none or too old, no contact (holds the slow request back), contact or direct contact before; values [[ms, dBm], ...]],
    //  how long a third signal waited for its calculation [[ms, length in ms], ...] (-1: still waiting at the end),
    //  [ACRE2's signal model (2 = LOS Multipath, only then there is an estimate), the relay addon's state of rejected relays]]
    case "listen": {
        _arguments params ["_speakerId", "_speaker", "_radio", "_seconds", ["_tower", objNull], ["_move", []], ["_probe", false]];
        mptest_listen = createHashMapFromArray [
            ["speaker", _speaker], ["tower", _tower], ["start", 0], ["frames", 0],
            ["first", -1], ["last", -1], ["best", 0], ["dead", -1], ["changes", []],
            ["firstRelay", -1], ["lastRelay", -1], ["value", []], ["before", []], ["after", []],
            ["open", 0], ["wait", 0], ["bestLate", 0],
            ["move", _move], ["unit", player], ["gap", -1], ["gaps", []],
            ["radio", _radio], ["asked", -1], ["direct", []],
            ["estimateKeys", (([] call acre_api_fnc_getCurrentRadioList) select { ([_x] call acre_api_fnc_getBaseRadio) isEqualTo "ACRE_PRC152" }) apply { [format ["acrex_relay_estimate_%1_%2", _radio, _x], _x] }],
            ["estimate", [0, 0, 0, []]],
            ["probe", _probe], ["probeOpen", ["", -1000]], ["probes", []],
            ["keys", ([] call acre_api_fnc_getCurrentRadioList) apply { _radio + ">" + _x }]
        ];
        private _netId = netId _speaker;
        if ( _move isNotEqualTo [] ) then { call _fnc_protect };

        private _handler = -1;
        private _extHandler = -1;
        isNil {
            acre_sys_core_previousSortedParams = [[], []];
            // forget the relay of the last transmission
            { acrex_relay_lastRelayUse set [_x, ""] } forEach (mptest_listen get "keys");
            mptest_listen set ["start", diag_tickTime];
            [str _speakerId, "0", _netId, "1", _radio] call acre_sys_core_fnc_remoteStartSpeaking;

            // ACRE2's extension has finished a path: one of the direct ones of this transmitter?
            _extHandler = addMissionEventHandler ["ExtensionCallback", {
                params ["_name", "", "_data"];
                if ( _name isNotEqualTo "ACRE_TR" || { !((mptest_listen get "radio") in _data) } || { "acrex_relay" in _data } ) exitWith {};
                private _answer = ((parseSimpleArray _data) param [1, []]) param [0, []];
                if ( !(_answer isEqualType []) || { count _answer < 2 } || { ((_answer select 0) find ((mptest_listen get "radio") + "_")) != 0 } ) exitWith {};
                private _ms = round ((diag_tickTime - (mptest_listen get "start")) * 1000);
                private _asked = mptest_listen get "asked";
                // shorter than a frame: never seen as running
                if ( _asked < 0 ) then { _asked = _ms };
                (mptest_listen get "direct") pushBack [_asked, _ms - _asked, _answer select 1];
                mptest_listen set ["asked", -1];
            }];

            _handler = addMissionEventHandler ["EachFrame", {
                private _ms = round ((diag_tickTime - (mptest_listen get "start")) * 1000);
                mptest_listen set ["frames", (mptest_listen get "frames") + 1];

                // ACRE2 is waiting for the direct signal since this frame
                if ( (mptest_listen get "asked") < 0 && { (missionNamespace getVariable [(mptest_listen get "radio") + "_running_count", 0]) > 0 } ) then {
                    mptest_listen set ["asked", _ms];
                };

                // the moving receiver: [from ATL, to ATL, start ms, end ms]
                (mptest_listen get "move") params [["_from", []], ["_to", []], ["_moveStart", 0], ["_moveEnd", 0]];
                // never pull a new unit along after a death
                if ( _from isNotEqualTo [] && { _ms >= _moveStart } && { _ms <= _moveEnd } && { alive player } && { player isEqualTo (mptest_listen get "unit") } ) then {
                    private _pos = vectorLinearConversion [_moveStart, _moveEnd, _ms, _from, _to, true];
                    player setPosATL [_pos select 0, _pos select 1, 0];
                    player setVelocity [0, 0, 0];
                };

                // standing again: damage on, even if the script that waits for the end was aborted
                if ( _from isNotEqualTo [] && { _ms > _moveEnd + 2000 } && { !isDamageAllowed player } ) then { player allowDamage true };

                // requests of the relay addon in the queue of ACRE2's extension, and the longest time one took, in ms
                private _open = 0;
                {
                    // not the test's own ones
                    if ( "mptest_" in _x ) then { continue };
                    _y params ["", "_requested", "_waiting", "_received"];
                    if ( _waiting ) then { _open = _open + 1 };
                    private _wait = ([_received, diag_tickTime] select _waiting) - _requested;
                    if ( _requested >= (mptest_listen get "start") ) then { mptest_listen set ["wait", (mptest_listen get "wait") max round (_wait * 1000)] };
                } forEach acrex_relay_legs;
                mptest_listen set ["open", (mptest_listen get "open") max _open];

                // per receiving radio: [[speaker, transmitting radio, [quality, dBm], parameters], ...]
                private _quality = 0;
                private _dBm = -992;
                {
                    {
                        _x params ["_unit", "", "_signal"];
                        if ( _unit isEqualTo (mptest_listen get "speaker") && { (_signal select 0) >= _quality } ) then {
                            _quality = _signal select 0;
                            _dBm = _signal select 1;
                        };
                    } forEach _x;
                } forEach (acre_sys_core_previousSortedParams select 1);

                if ( _quality > 0 ) then {
                    if ( (mptest_listen get "first") < 0 ) then { mptest_listen set ["first", _ms] };
                    mptest_listen set ["last", _ms];
                    mptest_listen set ["best", _quality max (mptest_listen get "best")];
                    // after a teleport ACRE2 still uses one late answer for the old positions in the first half second
                    if ( _ms > 1000 ) then { mptest_listen set ["bestLate", _quality max (mptest_listen get "bestLate")] };
                };

                // the relay that carries the signal now ("" = direct)
                private _relay = "";
                {
                    private _used = acrex_relay_lastRelayUse getOrDefault [_x, ""];
                    if ( _used isNotEqualTo "" ) then { _relay = _used };
                } forEach (mptest_listen get "keys");
                if ( _quality > 0 && { _relay isNotEqualTo "" } ) then {
                    if ( (mptest_listen get "firstRelay") < 0 ) then { mptest_listen set ["firstRelay", _ms] };
                    mptest_listen set ["lastRelay", _ms];
                };

                // the relay addon's estimate: standing the whole time, moving only during the movement
                if ( _from isEqualTo [] || { _ms >= _moveStart && { _ms <= _moveEnd } } ) then {
                    // the best estimate of this player's radios: -1 none, 0 no contact. Only a fresh one counts (the relay addon
                    // renews it every 20 s, sooner while moving), and after direct contact it isn't used at all
                    private _quality = -1;
                    private _dBm = -992;
                    {
                        _x params ["_key", "_rx"];
                        (acrex_relay_legs getOrDefault [_key, [-992, -1, false, -1]]) params ["_value", "", "", "_received"];
                        private _lastDirect = ((missionNamespace getVariable ["acrex_relay_directQuality", createHashMap]) getOrDefault [(mptest_listen get "radio") + ">" + _rx, []]) param [1, 0];
                        if ( _lastDirect > 0 ) then { _quality = _quality max _lastDirect };
                        if ( _received > 0 && { _value != -992 } && { diag_tickTime - _received <= 21 } ) then {
                            _quality = _quality max ([_value, _rx] call acrex_relay_fnc_dbmToPx);
                            _dBm = _dBm max _value;
                        };
                    } forEach (mptest_listen get "estimateKeys");
                    private _estimate = mptest_listen get "estimate";
                    private _kind = [[1, 2] select (_quality > 0), 0] select (_quality < 0);
                    _estimate set [_kind, (_estimate select _kind) + 1];
                    private _values = _estimate select 3;
                    if ( _values isEqualTo [] || { count _values < 30 && { ((_values select (count _values - 1)) select 1) != _dBm } } ) then { _values pushBack [_ms, _dBm] };
                };

                // a third signal on this client: a 10 m path once a second, one at a time. It waits in the same queue
                if ( mptest_listen get "probe" ) then {
                    (mptest_listen get "probeOpen") params [["_probeId", ""], ["_probeAsked", -1000]];
                    if ( _probeId isNotEqualTo "" && { !((acrex_relay_legs getOrDefault [_probeId, [0, 0, false]]) select 2) } ) then {
                        (mptest_listen get "probes") pushBack [_probeAsked, _ms - _probeAsked];
                        acrex_relay_legs deleteAt _probeId;
                        _probeId = "";
                        mptest_listen set ["probeOpen", ["", _probeAsked]];
                    };
                    if ( _probeId isEqualTo "" && { _ms - _probeAsked >= 1000 } ) then {
                        _probeId = format ["mptest_third_%1", diag_frameNo];
                        private _pos = getPosASL player vectorAdd [0, 0, 2];
                        [_probeId, _pos, [0, 1, 0], "ACRE_120CM_VHF_TNC", _pos vectorAdd [10, 0, 0], [0, 1, 0], "ACRE_120CM_VHF_TNC", 60, 5000] call acrex_relay_fnc_calcLeg;
                        mptest_listen set ["probeOpen", [_probeId, _ms]];
                    };
                };

                // silent again after the first contact over a relay
                private _gap = mptest_listen get "gap";
                if ( _quality <= 0 && { _gap < 0 } && { (mptest_listen get "firstRelay") >= 0 } ) then { mptest_listen set ["gap", _ms] };
                if ( _quality > 0 && { _gap >= 0 } ) then {
                    (mptest_listen get "gaps") pushBack [_gap, _ms - _gap];
                    mptest_listen set ["gap", -1];
                };

                private _old = mptest_listen get "value";
                private _value = [_quality, _dBm, _relay];
                private _changed = _value isNotEqualTo (_old select [1, 3]);
                private _changes = mptest_listen get "changes";
                if ( _changed && { count _changes < 10 } ) then { _changes pushBack ([_ms] + _value) };

                private _tower = mptest_listen get "tower";
                if ( (mptest_listen get "dead") < 0 && { !isNull _tower } && { !alive _tower } ) then {
                    mptest_listen set ["dead", _ms];
                    mptest_listen set ["before", _old];
                    (mptest_listen get "after") pushBack ([_ms] + _value);
                    _changed = false;
                };
                if ( _changed && { (mptest_listen get "dead") >= 0 } && { count (mptest_listen get "after") < 5 } ) then {
                    (mptest_listen get "after") pushBack ([_ms] + _value);
                };
                mptest_listen set ["value", [_ms] + _value];
            }];
        };

        uiSleep _seconds;

        // the relay used by any of this player's radios
        private _used = "";
        {
            private _relay = acrex_relay_lastRelayUse getOrDefault [_radio + ">" + _x, ""];
            if ( _relay isNotEqualTo "" ) then { _used = _relay };
        } forEach ([] call acre_api_fnc_getCurrentRadioList);

        // where the signal starts and ends as this client knows it: [radio, antenna, position ASL, direction]
        // Unscheduled like ACRE2 does it: scheduled, its findAntenna logs an error for a radio that was in a rack before
        private _antennas = [];
        isNil {
            _antennas = ([_radio] + (([] call acre_api_fnc_getCurrentRadioList) select { "acre_prc152" in toLower _x })) apply {
                (([_x] call acrex_relay_fnc_getAntennas) param [0, []]) params [["_antenna", ""], "", ["_pos", []], ["_dir", []]];
                [_x, _antenna, _pos, _dir]
            };
        };
        ["R03", "INFO", format ["2P antennas | transmitter, then the own PRC-152s: %1", _antennas]] call mptest_fnc_log;

        // both signal functions in the same frame with the same arguments: the relay must never make the direct signal worse.
        // Only at the end, so it doesn't start a calculation before ACRE2 does
        private _compare = [];
        isNil {
            {
                private _call = [60, 5000, _x, _radio];
                // ACRE2's own quality belongs to the signal before this one: take the quality of this dBm value
                private _dBm = (_call call acrex_relay_directSignalFunc) param [1, -992];
                _compare pushBack [_x, [[_dBm, _x] call acrex_relay_fnc_dbmToPx, _dBm], _call call acrex_relay_fnc_getSignal];
            } forEach ((([] call acre_api_fnc_getCurrentRadioList) apply { toLower _x }) select { "acre_prc152" in _x });
            removeMissionEventHandler ["EachFrame", _handler];
            removeMissionEventHandler ["ExtensionCallback", _extHandler];
            // still open at the end
            private _ms = round ((diag_tickTime - (mptest_listen get "start")) * 1000);
            if ( (mptest_listen get "gap") >= 0 ) then { (mptest_listen get "gaps") pushBack [mptest_listen get "gap", _ms - (mptest_listen get "gap")] };
            (mptest_listen get "probeOpen") params ["_probeId", "_probeAsked"];
            if ( _probeId isNotEqualTo "" ) then { (mptest_listen get "probes") pushBack [_probeAsked, -1] };
            if ( (mptest_listen get "asked") >= 0 ) then { (mptest_listen get "direct") pushBack [mptest_listen get "asked", -1, -992] };
            [str _speakerId, _netId] call acre_sys_core_fnc_remoteStopSpeaking;
        };

        [
            mptest_listen get "first",
            mptest_listen get "best",
            mptest_listen get "last",
            _used,
            mptest_listen get "dead",
            round ((mptest_listen get "frames") / _seconds),
            mptest_listen get "changes",
            mptest_listen get "firstRelay",
            mptest_listen get "lastRelay",
            mptest_listen get "before",
            mptest_listen get "after",
            _compare,
            [mptest_listen get "open", mptest_listen get "wait"],
            mptest_listen get "bestLate",
            mptest_listen get "gaps",
            mptest_listen get "direct",
            mptest_listen get "estimate",
            mptest_listen get "probes",
            [acre_sys_signal_signalModel, missionNamespace getVariable ["acrex_relay_rejected", []]]
        ]
    };

    default { [] };
};

if ( !isDamageAllowed player ) then { player allowDamage true };
missionNamespace setVariable [_key, _result, 2];
