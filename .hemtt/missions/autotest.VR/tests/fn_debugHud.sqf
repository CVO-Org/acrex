/*
* Author: Zorn
* Suite: radio HUD of the debug addon (module acrex_debug_moduleHud).
* In single player nobody else transmits, so the tests play the parts ACRE2 and the relay addon have in a real
* game: ACRE2's speaking events and the relay addon's last signal result for a radio pair (acrex_relay_lastSignal).
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["debugHud"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

// the transmitting radio is a real one (set in the second test): other listeners of ACRE2's event ask ACRE2 about it
#define TX_ID autotest_hudTx
#define RX_ID "acre_prc152_id_101"
#define PAIR (TX_ID + ">" + RX_ID)

[
    ["Config: module, attributes, functions", {
        private _cfg = configFile >> "CfgVehicles" >> "acrex_debug_moduleHud";
        ["module exists", isClass _cfg] call autotest_fnc_check;
        ["scope / function", [getNumber (_cfg >> "scope"), getText (_cfg >> "function")], [2, "acrex_debug_fnc_moduleHud"]] call autotest_fnc_checkEqual;
        ["attributes", ["Share", "Hold"] select { !isClass (_cfg >> "Attributes" >> _x) }, []] call autotest_fnc_checkEqual;
        ["listed in CfgPatches units[]", "acrex_debug_moduleHud" in getArray (configFile >> "CfgPatches" >> "acrex_debug" >> "units")] call autotest_fnc_check;
        ["functions defined", ["moduleHud", "hudInit", "hudUpdate"] select { isNil format ["acrex_debug_fnc_%1", _x] }, []] call autotest_fnc_checkEqual;
        ["relay addon keeps the last signals", !isNil "acrex_relay_lastSignal"] call autotest_fnc_check;
    }],

    ["Someone transmits: a row with speaker, radio, signal and path", {
        params ["_ctx"];
        [true, 3] call acrex_debug_fnc_hudInit;
        private _ctrlReady = [{ !isNull (uiNamespace getVariable ["acrex_debug_hudCtrl", controlNull]) }, 5] call autotest_fnc_waitFor;
        ["HUD on the screen", _ctrlReady] call autotest_fnc_check;

        private _group = createGroup [west, true];
        private _speaker = _group createUnit ["B_Soldier_F", (getPosATL player) vectorAdd [5, 0, 0], [], 0, "CAN_COLLIDE"];
        _ctx set ["speaker", _speaker];

        if (backpack player isEqualTo "") then {
            player addBackpack "B_AssaultPack_rgr";
            _ctx set ["addedBackpack", true];
        };
        private _before = [] call acre_api_fnc_getCurrentRadioList;
        player addItemToBackpack "ACRE_PRC152";
        private _fnc_new = { (([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" } };
        [{ (_this select 0) call (_this select 1) isNotEqualTo [] }, 30, [_before, _fnc_new]] call autotest_fnc_waitFor;
        autotest_hudTx = (_before call _fnc_new) param [0, ""];
        ["a radio for the speaker within 30 s", TX_ID isNotEqualTo ""] call autotest_fnc_check;
        if (TX_ID isEqualTo "") exitWith {};
        // its own random name: one given with setName right after createUnit did not stay
        private _speakerName = name _speaker;
        ["the speaker has a name of its own", !(_speakerName in ["", name player]), _speakerName] call autotest_fnc_check;

        ["acre_remoteStartedSpeaking", [_speaker, 1, TX_ID]] call CBA_fnc_localEvent;
        acrex_relay_lastSignal set [PAIR, [0.75, -80, "", diag_tickTime]];
        sleep 0.6;

        private _key = format ["%1@%2", PAIR, name player];
        private _row = acrex_debug_hudRows getOrDefault [_key, []];
        [format ["row %1", _row]] call autotest_fnc_log;
        ["row for the pair", _row isNotEqualTo []] call autotest_fnc_check;
        ["speaker, listener", _row select [0, 2], [_speakerName, name player]] call autotest_fnc_checkEqual;
        ["radio name", "152" in (_row param [2, ""]), _row param [2, ""]] call autotest_fnc_check;
        ["quality, dBm", _row select [3, 2], [0.75, -80]] call autotest_fnc_checkEqual;
        ["path direct", _row param [5, ""], localize "STR_acrex_debug_path_direct"] call autotest_fnc_checkEqual;

        private _text = acrex_debug_hudText;
        [format ["HUD text: %1", _text]] call autotest_fnc_log;
        ["HUD shows the speaker and the quality", _speakerName in _text && { "75%" in _text }, _text] call autotest_fnc_check;
    }, 60],

    ["Over a relay: the path names the relay", {
        params ["_ctx"];
        private _relay = [(getPosATL player) vectorAdd [0, 300, 0], "acrex_relay_medium"] call acrex_debug_fnc_coverageAddRelay;
        _ctx set ["relay", _relay];
        private _found = [{ (call acrex_relay_fnc_getRelays) findIf { (_x get "object") isEqualTo _this } != -1 }, 15, _relay] call autotest_fnc_waitFor;
        ["relay registered", _found] call autotest_fnc_check;
        private _relays = call acrex_relay_fnc_getRelays;
        private _index = _relays findIf { (_x get "object") isEqualTo _relay };
        private _id = (_relays param [_index, createHashMap]) getOrDefault ["id", ""];

        acrex_relay_lastSignal set [PAIR, [0.5, -84, _id, diag_tickTime]];
        sleep 0.6;
        private _row = acrex_debug_hudRows getOrDefault [format ["%1@%2", PAIR, name player], []];
        private _path = _row param [5, ""];
        [format ["path: %1", _path]] call autotest_fnc_log;
        ["path over the relay", (localize "STR_acrex_debug_path_via") in _path && { format ["R%1", _index] in _path }, _path] call autotest_fnc_check;
    }, 30],

    ["Another player's reception arrives and is listed", {
        private _row = ["Someone", "Listener X", "AN/PRC-152", 0.3, -100, "direct", 0, true];
        ["acrex_debug_hudReport", ["remote@Listener X", _row]] call CBA_fnc_localEvent;
        sleep 0.4;
        private _stored = acrex_debug_hudRows getOrDefault ["remote@Listener X", []];
        ["stored, marked as not from this machine", [_stored param [1, ""], _stored param [7, true]], ["Listener X", false]] call autotest_fnc_checkEqual;
        private _text = acrex_debug_hudText;
        ["on the HUD", "Listener X" in _text, _text] call autotest_fnc_check;

        // two rows of the same moment, as one update writes them
        private _now = diag_tickTime;
        acrex_debug_hudRows set ["remote@Listener Y", ["Someone", "Listener Y", "AN/PRC-152", 0.3, -100, "direct", _now, false]];
        acrex_debug_hudRows set ["remote@Listener Z", ["Someone", "Listener Z", "AN/PRC-152", 0.9, -90, "relay", _now, false]];
        sleep 0.4;
        _text = acrex_debug_hudText;
        ["two rows of the same time: both on the HUD", ["Listener Y", "Listener Z"] select { !(_x in _text) }, []] call autotest_fnc_checkEqual;
    }],

    ["Rows go after the hold time; the HUD can be hidden", {
        params ["_ctx"];
        ["acre_remoteStoppedSpeaking", [_ctx get "speaker"]] call CBA_fnc_localEvent;
        ["speaker marked as stopped", (acrex_debug_hudSpeakers getOrDefault [TX_ID, [objNull, true]]) select 1, false] call autotest_fnc_checkEqual;
        acrex_relay_lastSignal deleteAt PAIR;
        private _gone = [{ count acrex_debug_hudRows == 0 }, 8] call autotest_fnc_waitFor;
        ["all rows gone within 8 s (hold 3 s)", _gone, count acrex_debug_hudRows] call autotest_fnc_check;

        acrex_debug_hudShow = false;
        sleep 0.4;
        ["hidden", ctrlShown (uiNamespace getVariable ["acrex_debug_hudCtrl", controlNull]), false] call autotest_fnc_checkEqual;

        deleteVehicle (_ctx get "speaker");
        deleteVehicle (_ctx get "relay");
        player removeItem TX_ID;
        if (_ctx getOrDefault ["addedBackpack", false]) then { removeBackpack player };
        autotest_hudTx = nil;
    }, 30]
]
