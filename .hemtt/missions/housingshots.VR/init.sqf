// Housing shots: pictures of the radio housings, in Screenshots\acrex_housings\<name>.png:
//   desk_row        every radio in a desk station (in-game model or placeholder)
//   desk_<radio>    each of them close up
//   desk_side, desk_back, desk_handset
//   desk_looks      colours x wear
//   vanilla_near, vanilla_far, night_near: next to a vanilla generator and a soldier, 2 m and 10 m away, and at night
//   front_1m, front_10m: the handset and its cord, for the LODs
//   case, mast, tower: closed and open, with radios; the case's lid and the cabinets' doors turn on their hinges
//   case_eye: the open case as a standing player sees it, eyes 1.7 m up and 1.5 m away
// Also logs where each radio model ended up ("radio|...") and the size of the station next to a man ("desk_scale").
// The RPT gets "[acrex][housingshots] ..." lines: one "shot|<name>|true" per picture, "done|true" at the end.
// Screenshots need HDR quality >= 16 and no -profiles parameter. The screenshot command leaves out the UI.
//
// Run it chained last, after a modset:  hemtt launch default housingshots

if !( hasInterface ) exitWith {};

// the backslash written as a character code, so no tool reads it as an escape
#define FOLDER ("acrex_housings" + toString [92])

housingshots_fnc_log = { diag_log text ("[acrex][housingshots] " + (_this joinString "|")); };

// a moment after the camera jumps (camCommit 0) for the motion blur to settle, and a few frames after the shot, as the
// file is written a few frames later - moving on too early puts the next view into it
housingshots_fnc_shot = {
    params ["_name"];
    uiSleep 0.6;
    private _ok = screenshot (FOLDER + _name + ".png");
    if !( _ok ) then { ["ERROR", "screenshot failed", _name] call housingshots_fnc_log; };
    private _frame = diag_frameNo;
    waitUntil { diag_frameNo > _frame + 2 };
    ["shot", _name, str _ok] call housingshots_fnc_log;
    _ok
};

// the camera from a point to a point, both in world (AGL) positions
housingshots_fnc_aim = {
    params ["_cam", "_from", "_to", ["_fov", 0.75]];
    _cam camSetPos _from;
    _cam camSetTarget _to;
    _cam camSetFov _fov;
    _cam camCommit 0;
};

[] spawn {
    if ( isClass (configFile >> "CfgPatches" >> "cba_settings") ) then {
        waitUntil { missionNamespace getVariable ["cba_settings_ready", false] };
    };
    waitUntil { !isNull player && { time > 1 } };
    uiSleep 1;

    // fixed light and weather, so pictures of different runs compare
    setDate [2035, 6, 21, 12, 0];
    0 setFog 0;
    0 setOvercast 0;
    forceWeatherChange;
    showCinemaBorder false;
    cameraEffectEnableHUD false;

    // --- scene: away from the player, on the VR ground
    private _origin = (getPosATL player) vectorAdd [0, 40, 0];
    _origin set [2, 0];
    private _spawned = [];

    housingshots_fnc_desk = {
        params ["_offset", "_radio", "_colour", "_wear"];
        private _desk = createVehicle ["acrex_housings_desk_station", [0, 0, 0], [], 0, "CAN_COLLIDE"];
        _desk setPosATL (_origin vectorAdd _offset);
        _desk setDir 180;   // the front to the camera, which stands south
        _spawned pushBack _desk;
        private _look = [_desk, _colour, _wear] call acrex_housings_fnc_setLook;
        private _model = [_desk, 1, _radio] call acrex_housings_fnc_setRadio;
        ["radio", _radio, str _look, getModelInfo _model param [1, "none"], str (_desk worldToModel ASLToAGL getPosWorld _model)] call housingshots_fnc_log;
        _desk
    };

    private _radios = ["", "prc77", "prc117f", "sem70", "prc152", "prc148"];
    private _desks = _radios apply { [[(_radios find _x) * 0.55, 0, 0], _x, "gray", "light"] call housingshots_fnc_desk };
    {
        private _colour = _x;
        private _column = _forEachIndex;
        {
            [[_column * 0.6, 6 + _forEachIndex * 0.6, 0], ["prc117f", "prc77", "sem70"] select _forEachIndex, _colour, _x] call housingshots_fnc_desk;
        } forEach ["new", "light", "weathered"];
    } forEach ["gray", "olive", "black", "sand"];

    // the other housings, closed and open
    housingshots_fnc_other = {
        params ["_class", "_offset", "_source", "_phase", "_radios", "_colour", ["_racks", 0]];
        private _housing = createVehicle ["acrex_housings_" + _class, [0, 0, 0], [], 0, "CAN_COLLIDE"];
        _housing setPosATL (_origin vectorAdd _offset);
        _housing setDir 180;
        _spawned pushBack _housing;
        private _look = [_housing, _colour, "light"] call acrex_housings_fnc_setLook;
        _housing animateSource [_source, _phase, true];
        if (_racks > 0) then { [_housing, _racks] call acrex_housings_fnc_setRacks };
        { [_housing, _forEachIndex + 1, _x] call acrex_housings_fnc_setRadio } forEach _radios;
        ["housing", _class, str _look, str (_housing animationSourcePhase _source)] call housingshots_fnc_log;
        _housing
    };
    ["relay_case", [10, 0, 0], "lid", 0, [""], "black"] call housingshots_fnc_other;
    ["relay_case", [10.8, 0, 0], "lid", 1, ["sem70"], "black"] call housingshots_fnc_other;
    ["relay_case", [11.5, 0, 0], "lid", 1, ["prc77"], "olive"] call housingshots_fnc_other;
    ["cabinet", [15, 0, 0], "door", 0, [""], "olive", 1] call housingshots_fnc_other;
    ["cabinet", [16.2, 0, 0], "door", 1, ["prc77"], "gray", 1] call housingshots_fnc_other;
    ["cabinet", [20, 0, 0], "door", 0, ["", "", ""], "sand", 3] call housingshots_fnc_other;
    ["cabinet", [21.3, 0, 0], "door", 1, ["sem70", "prc152", "prc77"], "gray", 3] call housingshots_fnc_other;

    // for the scale
    private _man = createAgent ["C_man_1", _origin vectorAdd [-0.7, 0.2, 0], [], 0, "CAN_COLLIDE"];
    _man setPosATL (_origin vectorAdd [-0.7, 0.2, 0]);
    _man setDir 180;
    _man enableSimulation false;
    _spawned pushBack _man;

    // next to vanilla: a generator and a soldier, the lamps on
    private _generator = createVehicle ["Land_Portable_generator_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
    _generator setPosATL (_origin vectorAdd [26, 0, 0]);
    _generator setDir 180;
    private _soldier = createAgent ["B_Soldier_F", _origin vectorAdd [27.8, 0.2, 0], [], 0, "CAN_COLLIDE"];
    _soldier setPosATL (_origin vectorAdd [27.8, 0.2, 0]);
    _soldier setDir 180;
    _soldier enableSimulation false;
    _spawned append [_generator, _soldier];
    private _lit = [
        [[25.1, 0, 0], "prc77", "olive", "light"] call housingshots_fnc_desk,
        [[24.5, 0, 0], "sem70", "gray", "weathered"] call housingshots_fnc_desk,
        ["relay_case", [26.9, 0, 0], "lid", 0, [""], "olive"] call housingshots_fnc_other,
        ["cabinet", [28.8, 0, 0], "door", 1, ["prc77"], "olive", 1] call housingshots_fnc_other,
        ["cabinet", [30, 0, 0], "door", 1, ["sem70", "prc117f", "prc77"], "gray", 3] call housingshots_fnc_other
    ];
    {
        private _index = getArray (configOf _x >> "hiddenSelections") find "lamp";
        _x setObjectTexture [_index, "#(argb,8,8,3)color(0.45,0.7,0.12,1.0,CO)"];
        _x setObjectMaterial [_index, "zrn\acrex\addons\housings\data\lamp_on.rvmat"];
    } forEach _lit;

    // three strengths of the lamp side by side: the addon's, a quarter and a tenth of it
    private _lamps = [23.9, 23.4, 22.9] apply { [[_x, 0, 0], "prc117f", "gray", "light"] call housingshots_fnc_desk };
    {
        private _index = getArray (configOf _x >> "hiddenSelections") find "lamp";
        _x setObjectTexture [_index, "#(argb,8,8,3)color(0.45,0.7,0.12,1.0,CO)"];
        _x setObjectMaterial [_index, ["zrn\acrex\addons\housings\data\lamp_on.rvmat", getMissionPath "lamp_quarter.rvmat", getMissionPath "lamp_tenth.rvmat"] select _forEachIndex];
        ["lamp", str _forEachIndex, getObjectMaterials _x select _index] call housingshots_fnc_log;
    } forEach _lamps;

    private _cam = "camera" camCreate (_origin vectorAdd [0, -5, 2]);
    _cam cameraEffect ["internal", "back"];
    uiSleep 2;  // let the textures stream in

    // [file, camera, target, field of view], from the first station
    private _shots = [
        ["desk_row",     [1.4, -3.2, 0.9], [1.4, 0, 0.15], 0.6],
        ["desk_scale",   [0, -3.5, 1.2], [0, 0, 0.8], 0.6],
        ["desk_side",    [1.75, -1.0, 0.6], [1.1, 0, 0.15], 0.4],
        ["desk_back",    [0.7, 1.3, 0.6], [1.1, 0, 0.15], 0.4],
        ["desk_handset", [1.5, -0.65, 0.28], [1.17, -0.2, 0.09], 0.4],
        ["desk_looks",   [0.9, 3.4, 1.9], [0.9, 6.5, 0.1], 0.55],
        ["front_1m",     [24.55, -1.18, 0.35], [24.5, -0.18, 0.12], 0.6],
        ["lamp_day",     [23.4, -1.5, 0.7], [23.4, 0, 0.15], 0.5],
        ["front_10m",    [24.6, -10, 1.6], [24.8, 0, 0.15], 0.12],
        ["vanilla_near", [25.7, -2.6, 1.3], [25.7, 0, 0.3], 0.6],
        ["vanilla_far",  [27.3, -10, 1.7], [27.3, 0, 0.8], 0.35],
        ["vanilla_soldier", [28.6, -4.2, 1.6], [28.6, 0, 0.9], 0.6],
        ["case_pair",    [10.8, -2.2, 1.2], [10.8, 0, 0.4], 0.6],
        ["case_inside",  [10.9, -0.8, 1.25], [10.8, 0, 0.42], 0.5],
        ["case_eye",     [11.15, -1.5, 1.7], [11.15, 0, 0.4], 0.6],
        ["mast_pair",    [15.6, -3.6, 1.6], [15.6, -0.2, 1.1], 0.5],
        ["mast_inside",  [16.4, -1.9, 1.55], [16.15, -0.3, 1.22], 0.4],
        ["tower_pair",   [20.6, -3.6, 1.5], [20.6, 0, 0.65], 0.5],
        ["tower_inside", [21.5, -1.9, 1.2], [21.25, 0, 0.7], 0.5]
    ];
    {
        private _name = [_x, "empty"] select (_x == "");
        private _side = _forEachIndex * 0.55;
        _shots pushBack [format ["desk_%1", _name], [_side + 0.25, -0.85, 0.42], [_side, -0.1, 0.17], 0.45];
    } forEach _radios;
    {
        _x params ["_file", "_from", "_to", "_fov"];
        [_cam, _origin vectorAdd _from, _origin vectorAdd _to, _fov] call housingshots_fnc_aim;
        uiSleep 0.5;
        [_file] call housingshots_fnc_shot;
    } forEach _shots;

    // the lamps at night
    // full moon, so the housings show as well
    private _dates = [];
    for "_day" from 1 to 30 do { _dates pushBack [moonPhase [2035, 6, _day, 0, 30], _day]; };
    _dates sort false;
    setDate [2035, 6, _dates select 0 select 1, 0, 30];
    uiSleep 3;
    {
        _x params ["_file", "_from", "_to", "_fov"];
        [_cam, _origin vectorAdd _from, _origin vectorAdd _to, _fov] call housingshots_fnc_aim;
        uiSleep 0.5;
        [_file] call housingshots_fnc_shot;
    } forEach [
        ["night_near", [25.0, -1.8, 0.8], [25.0, 0, 0.2], 0.6],
        ["night_lamps", [23.4, -1.5, 0.7], [23.4, 0, 0.15], 0.5],
        ["night_lamps_10m", [23.4, -10, 1.7], [23.4, 0, 0.15], 0.3],
        ["night_mast", [28.9, -2.2, 1.5], [28.8, 0, 1.2], 0.5],
        ["night_far",  [27.3, -8, 1.7], [27.3, 0, 0.8], 0.5]
    ];

    // taking a radio out and a station away leaves nothing behind
    [_desks select 1, 1, ""] call acrex_housings_fnc_setRadio;
    private _model = (_desks select 3) getVariable ["acrex_housings_radioModels", createHashMap] getOrDefault [1, objNull];
    deleteVehicle (_desks select 3);
    uiSleep 0.5;
    ["cleanup", str isNull _model, str count ((_desks select 1) getVariable ["acrex_housings_radioModels", createHashMap])] call housingshots_fnc_log;

    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;
    { deleteVehicle _x } forEach _spawned;

    ["done", "true"] call housingshots_fnc_log;
    // flag for init3DEN.sqf: the editor quits the game once the preview has ended
    uiNamespace setVariable ["housingshots_done", true];
    endMission "END1";
    uiSleep 10;
    forceEnd;
};
