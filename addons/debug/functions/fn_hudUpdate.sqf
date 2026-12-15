#include "..\script_component.hpp"

/*
* Author: Zorn
* Updates the radio HUD (every HUD_INTERVAL seconds, from acrex_debug_fnc_hudInit):
* reads this machine's reception from the relay addon's last signal results, sends it to the other players
* (at most every HUD_SHARE_INTERVAL seconds per radio pair), drops rows older than the hold time and draws the list.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_debug_fnc_hudUpdate
*
* Public: No
*/

private _ctrl = uiNamespace getVariable [QGVAR(hudCtrl), controlNull];
if (!GVAR(hudShow)) exitWith { if (!isNull _ctrl) then { _ctrl ctrlShow false } };
if (isNull _ctrl) then {
    private _display = findDisplay 46;
    if (isNull _display) exitWith {};
    _ctrl = _display ctrlCreate ["RscStructuredText", -1];
    _ctrl ctrlSetBackgroundColor [0, 0, 0, 0.55];
    _ctrl ctrlSetPosition [safeZoneX + safeZoneW - 0.92, safeZoneY + safeZoneH * 0.2, 0.9, 0.1];
    _ctrl ctrlCommit 0;
    uiNamespace setVariable [QGVAR(hudCtrl), _ctrl];
};
if (isNull _ctrl) exitWith {};
_ctrl ctrlShow true;

private _now = diag_tickTime;
private _fnc_radioName = {
    params ["_radioId"];
    private _class = [_radioId] call acre_api_fnc_getBaseRadio;
    private _name = getText (configFile >> "CfgWeapons" >> _class >> "displayName");
    [_name, _class] select (_name isEqualTo "")
};

// this machine's reception: ACRE2 asks the signal function every 0.2 s per radio pair while someone transmits
private _relays = call EFUNC(relay,getRelays);
{
    _y params ["_px", "_dBm", "_relayId", "_time"];
    if (_now - _time > 1) then { continue };
    (_x splitString ">") params [["_txId", ""], ["_rxId", ""]];

    private _unit = (GVAR(hudSpeakers) getOrDefault [_txId, [objNull]]) select 0;
    private _path = localize LSTRING(path_direct);
    if (_relayId isEqualType []) then {
        // a chain: the relays from the speaker to the listener
        _path = format ["%1 %2", localize LSTRING(path_via), (_relayId apply {
            private _id = _x;
            format ["R%1", _relays findIf { (_x get "id") isEqualTo _id }]
        }) joinString " > "];
    };
    if (_relayId isEqualType 0) then {
        private _index = _relays findIf { (_x get "id") isEqualTo _relayId };
        private _object = (_relays param [_index, createHashMap]) getOrDefault ["object", objNull];
        _path = format ["%1 R%2 %3", localize LSTRING(path_via), _index, getText (configOf _object >> "displayName")];
    };
    private _key = format ["%1@%2", _x, name player];
    private _row = [[name _unit, "?"] select isNull _unit, name player, [_txId] call _fnc_radioName, _px, _dBm, _path, _now, true];
    GVAR(hudRows) set [_key, _row];

    if (GVAR(hudShare) && { _now - (GVAR(hudSent) getOrDefault [_key, -1e9]) >= HUD_SHARE_INTERVAL }) then {
        GVAR(hudSent) set [_key, _now];
        [QGVAR(hudReport), [_key, _row]] call CBA_fnc_remoteEvent;
    };
} forEach EGVAR(relay,lastSignal);

// rows of transmissions that ended a while ago go
private _old = (keys GVAR(hudRows)) select { _now - ((GVAR(hudRows) get _x) select 6) > GVAR(hudHold) };
{ GVAR(hudRows) deleteAt _x; GVAR(hudSent) deleteAt _x } forEach _old;

// draw: the newest first, rows not updated for a moment in grey
private _fnc_pad = { params ["_text", "_width"]; private _out = _text select [0, _width]; while { count _out < _width } do { _out = _out + " " }; _out };
private _fnc_color = {
    params ["_q"];
    private _class = format [QGVAR(q%1), [0, 1 + floor ((_q * 10) min 9.999)] select (_q >= 0.01)];
    ((getArray (configFile >> "CfgMarkerColors" >> _class >> "color")) select [0, 3]) call BIS_fnc_colorRGBtoHTML
};

private _lines = [format ["<t font='PuristaBold' size='1' color='%1'>%2</t>", DIARY_TITLE, toUpper localize LSTRING(hud)]];
if (GVAR(hudOwnRadio) isNotEqualTo "") then {
    _lines pushBack format ["<t color='%1'>%2</t>", DIARY_ON, format [localize LSTRING(hud_transmitting), [GVAR(hudOwnRadio)] call _fnc_radioName]];
};

// newest first; rows of one update have the same time, the index keeps sort from comparing the rows themselves
private _rows = [];
{ _rows pushBack [_x select 6, -_forEachIndex, _x] } forEach (values GVAR(hudRows));
_rows sort false;
if (_rows isEqualTo []) then {
    _lines pushBack format ["<t color='%1'>%2</t>", DIARY_DIM, localize LSTRING(hud_waiting)];
};
{
    (_x select 2) params ["_speaker", "_listener", "_radio", "_px", "_dBm", "_path", "_time"];
    private _live = _now - _time < 1.5;
    private _main = [DIARY_DIM, DIARY_VALUE] select _live;
    private _signal = [format ["%1%2", round (_px * 100), "%"], 5] call _fnc_pad;
    private _dBmText = [[format ["%1 dBm", round _dBm], "-"] select (_dBm < SIGNAL_MIN_VALID), 9] call _fnc_pad;
    _lines pushBack format ["<t font='EtelkaMonospacePro' size='0.8'><t color='%1'>%2</t><t color='%3'>%4</t><t color='%5'>%6</t><t color='%3'>%7</t><t color='%1'>%8</t></t>",
        _main, [format ["%1 > %2", _speaker select [0, 12], _listener select [0, 12]], 28] call _fnc_pad,
        DIARY_DIM, [_radio, 13] call _fnc_pad,
        [[_px] call _fnc_color, DIARY_DIM] select !_live, _signal,
        _dBmText, _path];
} forEach (_rows select [0, HUD_MAX_ROWS]);

GVAR(hudText) = _lines joinString "<br/>";   // the last text, also for tests
_ctrl ctrlSetStructuredText parseText GVAR(hudText);
private _pos = ctrlPosition _ctrl;
_pos set [3, ctrlTextHeight _ctrl + 0.01];
_ctrl ctrlSetPosition _pos;
_ctrl ctrlCommit 0;
