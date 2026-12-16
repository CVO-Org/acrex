// Relay case cable shots: pictures of Relay case cable, in Screenshots\acrex_cable\<name>.png:
//   nomast_*, mast_*   ground spike without and with mast, 2, 5 and 9.9 m from the case
//   *_side, *_plug, *_case          from the side, the connector of the ground spike, the end at the case
//   open_*, lid_<percent>           a case with a radio, and the cable in its lid while the lid opens
// The RPT gets "[acrex][cableshots] ..." lines: one "shot|<name>|true" per picture, "done|true" at the end.
// Screenshots need HDR quality >= 16 and no -profiles parameter. The screenshot command leaves out the UI.
//
// Run it chained last, after a modset:  hemtt launch default cableshots

if !( hasInterface ) exitWith {};

// the backslash written as a character code, so no tool reads it as an escape
#define FOLDER ("acrex_cable" + toString [92])

cableshots_fnc_log = { diag_log text ("[acrex][cableshots] " + (_this joinString "|")); };

// a moment after the camera jumps (camCommit 0) for the motion blur to settle, and a few frames after the shot, as the
// file is written a few frames later - moving on too early puts the next view into it
cableshots_fnc_shot = {
    params ["_name"];
    uiSleep 0.6;
    private _ok = screenshot (FOLDER + _name + ".png");
    if !( _ok ) then { ["ERROR", "screenshot failed", _name] call cableshots_fnc_log; };
    private _frame = diag_frameNo;
    waitUntil { diag_frameNo > _frame + 2 };
    ["shot", _name, str _ok] call cableshots_fnc_log;
    _ok
};

// the camera from a point to a point, both in world (AGL) positions
cableshots_fnc_aim = {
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

    // --- scene: away from the player, on the VR ground; six pairs of ground spike and case, 30 m apart
    private _origin = (getPosATL player) vectorAdd [0, 60, 0];
    _origin set [2, 0];
    private _spawned = [];
    private _sets = [];
    {
        _x params ["_name", "_class", "_distance"];
        private _pos = _origin vectorAdd [0, 30 * _forEachIndex, 0];
        private _gsa = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
        _gsa setVectorDirAndUp [[0, 1, 0], [0, 0, 1]];
        private _case = createVehicle ["acrex_relay_portable_deployed_olive", _pos vectorAdd [-_distance, 0, 0], [], 0, "CAN_COLLIDE"];
        [_case, _gsa] call acrex_racks_fnc_createCable;
        _spawned append [_gsa, _case];
        _sets pushBack [_name, _gsa, _case, _pos, _distance];
    } forEach [
        ["nomast_2m", "vhf30108spike", 2], ["nomast_5m", "vhf30108spike", 5], ["nomast_10m", "vhf30108spike", 9.9],
        ["mast_2m", "vhf30108Item", 2], ["mast_5m", "vhf30108Item", 5], ["mast_10m", "vhf30108Item", 9.9]
    ];

    private _cam = "camera" camCreate (_origin vectorAdd [0, -8, 2]);
    _cam cameraEffect ["internal", "back"];
    uiSleep 5;  // the ropes come to rest, the textures stream in

    {
        _x params ["_name", "_gsa", "_case", "_pos", "_distance"];
        private _middle = _pos vectorAdd [-_distance / 2, 0, [2.4, 1] select ("nomast" in _name)];
        private _plug = ASLToAGL (_gsa modelToWorldWorld ([_gsa] call acrex_racks_fnc_getConnectorPos));
        {
            _x params ["_view", "_from", "_to", "_fov"];
            [_cam, _from, _to, _fov] call cableshots_fnc_aim;
            uiSleep 1;
            [_name + "_" + _view] call cableshots_fnc_shot;
        } forEach [
            ["side", _middle vectorAdd [0, -5.5 min (_distance * -0.75), 0.3], _middle, 0.75],
            ["plug", _plug vectorAdd [0.5, -0.9, 0.3], _plug, 0.45],
            ["case", (getPosATL _case) vectorAdd [1.4, -1.5, 0.8], (getPosATL _case) vectorAdd [0.3, 0, 0.25], 0.5]
        ];
    } forEach _sets;

    // the case's front looks to +y
    // a case ready for use: lid open, radio in, next to its ground spike with mast
    private _case = (_sets select 4) select 2;
    [_case, ["ACRE_PRC117F"]] call acrex_racks_fnc_showRadios;
    [_case, true] call acrex_relay_portable_fnc_showCase;
    uiSleep 3;
    private _at = getPosATL _case;
    {
        _x params ["_view", "_from", "_to", "_fov"];
        [_cam, _at vectorAdd _from, _at vectorAdd _to, _fov] call cableshots_fnc_aim;
        uiSleep 1.5;
        ["open_" + _view] call cableshots_fnc_shot;
    } forEach [
        ["all", [1.5, -6.5, 1.7], [2.3, 0, 1.6], 0.9],
        ["front", [-0.7, 1.3, 1.3], [0, 0, 0.3], 0.6],
        ["back", [-0.7, -1.3, 1.3], [0, 0, 0.3], 0.6],
        ["top", [0, 0.45, 1.4], [0, 0, 0.3], 0.5],
        ["lid", [-0.06, 0.72, 0.95], [0, -0.1, 0.47], 0.5]
    ];
    // the cable between the case and its lid, on the way of the lid: it has nine shapes, and changes from
    // one to the next between 0.43 and 0.44
    [_cam, _at vectorAdd [-0.25, 0.85, 0.62], _at vectorAdd [0, -0.05, 0.47], 0.5] call cableshots_fnc_aim;
    {
        _case animateSource ["lid", _x, true];
        uiSleep 1;
        [format ["lid_%1", round (_x * 100)]] call cableshots_fnc_shot;
    } forEach [0, 0.15, 0.3, 0.43, 0.44, 0.6, 0.75, 1];
    { [_x select 2] call acrex_racks_fnc_removeCable } forEach _sets;
    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;
    { deleteVehicle _x } forEach _spawned;

    ["done", "true"] call cableshots_fnc_log;
    // flag for init3DEN.sqf: the editor quits the game once the preview has ended
    uiNamespace setVariable ["cableshots_done", true];
    endMission "END1";
    uiSleep 10;
    forceEnd;
};
