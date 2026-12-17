/*
* Author: Zorn
* The relay functions as they were before Radio Station Racks relayed without a ground spike (a2c9617), only to compare the time they
* take with the new ones in the same run (tests\fn_relayChains.sqf). Goes away once that is measured.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call compile preprocessFileLineNumbers "tests\oldRelayFunctions.sqf"
*
* Public: No
*/

autotest_old_cache = createHashMap;

autotest_old_fnc_getRelayRadios = {
    params ["_relay"];

    private _radio = _relay getOrDefault ["radio", ""];
    if (_radio isNotEqualTo "") exitWith { [toLower _radio] };

    private _rackObject = _relay getOrDefault ["rackObject", objNull];
    if (isNull _rackObject) exitWith { [] };

    private _id = _relay get "id";
    (autotest_old_cache getOrDefault [_id, [-1, []]]) params ["_time", "_radios"];
    if (diag_tickTime - _time < 1) exitWith { _radios };

    _radios = ([_rackObject] call acre_sys_rack_fnc_getVehicleRacks) apply { toLower ([_x] call acre_sys_rack_fnc_getMountedRadio) };
    // empty rack: ""; a radio that has no ID yet: its class, which ACRE2 can't be asked about
    _radios = _radios select { "_id_" in _x };
    autotest_old_cache set [_id, [diag_tickTime, _radios]];

    _radios
};

autotest_old_fnc_getForwardRadios = {
    params ["_relay"];

    private _radios = [_relay] call autotest_old_fnc_getRelayRadios;
    if (count _radios < 2 || { !(_relay getOrDefault ["groundSpike", false]) }) exitWith { _radios };

    private _connected = _radios findIf { !isNull ([_x] call acrex_relay_fnc_getRadioGroundSpike) };
    _radios select [_connected max 0, 1]
};

autotest_old_fnc_getRelayGroundSpike = {
    params ["_relay"];

    private _radio = ([_relay] call autotest_old_fnc_getForwardRadios) param [0, ""];
    if (_radio isEqualTo "") exitWith { objNull };

    [_radio] call acrex_relay_fnc_getRadioGroundSpike
};

autotest_old_fnc_isRelayUsable = {
    params ["_relay", "_rxId", "_txId"];

    if !(_relay get "active") exitWith { false };
    if !(alive (_relay get "object")) exitWith { false };

    private _radios = [_relay] call autotest_old_fnc_getRelayRadios;
    // a ground spike relay works only with a radio connected to a ground spike
    if ((_relay getOrDefault ["groundSpike", false]) && { isNull ([_relay] call autotest_old_fnc_getRelayGroundSpike) }) exitWith { false };
    if (_radios isEqualTo []) exitWith {
        isNull (_relay getOrDefault ["rackObject", objNull]) && { (_relay getOrDefault ["mode", "simple"]) isNotEqualTo "tuned" }
    };

    // someone transmits over one of the relay's radios, or one of them is the receiver: only the direct path counts
    if (toLower _rxId in _radios || { toLower _txId in _radios }) exitWith { false };

    ([_relay] call autotest_old_fnc_getForwardRadios) findIf { [_x] call acrex_relay_fnc_isRadioOn } != -1
};

autotest_old_fnc_canReceive = {
    params ["_relay", "", "_rxId", "_txId"];

    [_relay, _rxId, _txId] call autotest_old_fnc_isRelayUsable
};

autotest_old_fnc_getForwardRadio = {
    params ["_relay", "_frequency", "_rxId", "_txId"];

    if !([_relay, _frequency, _rxId, _txId] call autotest_old_fnc_canReceive) exitWith { nil };

    private _radios = [_relay] call autotest_old_fnc_getForwardRadios;
    if (_radios isEqualTo []) exitWith { if ([_relay, _frequency, ""] call acrex_relay_fnc_canSend) then { "" } else { nil } };

    private _tuned = (_relay getOrDefault ["mode", "simple"]) isEqualTo "tuned";
    private _index = _radios findIf {
        private _range = [_x] call acrex_relay_fnc_getRadioRange;
        _range isNotEqualTo [] && {
            if (_tuned) then {
                abs (([_x] call acrex_relay_fnc_getRadioFrequency) - _frequency) < 0.001
            } else {
                _frequency >= (_range select 0) && { _frequency <= (_range select 1) }
            }
        } && { [_x] call acrex_relay_fnc_isRadioOn } && { [_relay, _frequency, _x] call acrex_relay_fnc_canSend }
    };
    if (_index == -1) exitWith { nil };

    _radios select _index
};

autotest_old_fnc_getRelayAntenna = {
    params ["_relay"];

    private _object = _relay get "object";

    private _gsa = if (_relay getOrDefault ["groundSpike", false]) then { [_relay] call autotest_old_fnc_getRelayGroundSpike } else { objNull };
    if (!isNull _gsa) exitWith {
        private _antenna = getText (configOf _gsa >> "AcreComponents" >> "componentName");
        private _height = getNumber (configFile >> "CfgAcreComponents" >> _antenna >> "height");
        [
            (getPosASL _gsa) vectorAdd (vectorUp _gsa vectorMultiply _height),
            vectorDir _gsa,
            _antenna
        ]
    };

    [
        (getPosASL _object) vectorAdd [0, 0, _relay get "height"],
        vectorDir _object,
        _relay get "antenna"
    ]
};
