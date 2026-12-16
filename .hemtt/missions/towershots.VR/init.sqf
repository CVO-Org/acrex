// Pictures of the relay cabinet on every known tower, put there the way the module does it. To look for cabinets that float
// or stand in the tower's parts. The RPT gets "[acrex][towershots] ..." lines:
//   tower|<class>|<racks>|<height above the tower's position>|<floor below the base, in metres, x for none>
//   shot|<name>|true              pictures in Screenshots\acrex_towershots: <class>_front, _left, _back, _right, _foot, _far;
//                                 hanging on a mast also _clampN_side, _clampN_back, _clampN_above (N = 1 below, 2 above)
//   done|true

if !( hasInterface ) exitWith {};

#define FOLDER ("acrex_towershots" + toString [92])
#define TOWERS ["Land_TTowerBig_1_F", "Land_TTowerBig_2_F", "Land_TTowerSmall_1_F", "Land_TTowerSmall_2_F", "Land_Communication_F"]

towershots_fnc_log = { diag_log text ("[acrex][towershots] " + (_this joinString "|")); };

towershots_fnc_shot = {
    params ["_cam", "_name", "_from", "_to", "_fov"];
    _cam camSetPos _from;
    _cam camSetTarget _to;
    _cam camSetFov _fov;
    _cam camCommit 0;
    uiSleep 0.8;
    private _ok = screenshot (FOLDER + _name + ".png");
    private _frame = diag_frameNo;
    waitUntil { diag_frameNo > _frame + 2 };
    ["shot", _name, str _ok] call towershots_fnc_log;
};

[] spawn {
    if ( isClass (configFile >> "CfgPatches" >> "cba_settings") ) then {
        waitUntil { missionNamespace getVariable ["cba_settings_ready", false] };
    };
    private _until = diag_tickTime + 30;
    waitUntil { (!isNull player && { time > 1 } && { !isNil "acrex_relay_relays" }) || { diag_tickTime > _until } };
    uiSleep 1;

    setDate [2035, 6, 21, 12, 0];
    0 setFog 0;
    0 setOvercast 0;
    forceWeatherChange;
    showCinemaBorder false;
    cameraEffectEnableHUD false;

    private _origin = (getPosATL player) vectorAdd [0, 200, 0];
    _origin set [2, 0];
    private _cam = "camera" camCreate (_origin vectorAdd [0, -20, 5]);
    _cam cameraEffect ["internal", "back"];
    uiSleep 1;

    {
        private _class = _x;
        private _tower = createVehicle [_class, _origin, [], 0, "CAN_COLLIDE"];
        _tower setDir 0;
        _tower setPosATL _origin;
        uiSleep 0.2;
        private _cabinet = [_tower, ["prc117f", "prc152", ""], true, "", "sand"] call acrex_relay_towers_fnc_addCabinet;
        if (isNull _cabinet) then {
            ["ERROR", _class, "no cabinet"] call towershots_fnc_log;
            deleteVehicle _tower;
            continue
        };

        private _base = getPosASL _cabinet;
        private _hits = lineIntersectsSurfaces [_base vectorAdd [0, 0, 0.3], _base vectorAdd [0, 0, -2], _cabinet, objNull, true, 1, "ROADWAY", "GEOM"];
        private _floor = if (_hits isEqualTo []) then { "x" } else { ((_base select 2) - (_hits select 0 select 0 select 2)) toFixed 2 };
        private _racks = _cabinet getVariable ["acrex_housings_racks", 0];
        ["tower", _class, _racks, ((_base select 2) - (getPosASL _tower select 2)) toFixed 2, _floor] call towershots_fnc_log;

        private _middle = _cabinet modelToWorld [0, 0, 0.25 + 0.15 * _racks];
        private _fwd = vectorDir _cabinet;
        private _side = _fwd vectorCrossProduct [0, 0, 1];
        uiSleep 1;
        {
            _x params ["_name", "_ahead", "_aside", "_up", "_fov"];
            private _from = _middle vectorAdd (_fwd vectorMultiply _ahead) vectorAdd (_side vectorMultiply _aside) vectorAdd [0, 0, _up];
            [_cam, _class + "_" + _name, _from, _middle, _fov] call towershots_fnc_shot;
        } forEach [
            ["front",  2.2,  0.5, 0.4, 0.8],
            ["left",   0.5, -2.2, 0.4, 0.8],
            ["back",  -2.2, -0.5, 0.4, 0.8],
            ["right",  0.5,  2.2, 0.4, 0.8],
            ["far",     14,    9,   6, 0.7]
        ];
        private _foot = ASLToAGL _base;
        [_cam, _class + "_foot", _foot vectorAdd (_fwd vectorMultiply 1.3) vectorAdd (_side vectorMultiply 0.9) vectorAdd [0, 0, 0.35], _foot vectorAdd [0, 0, 0.1], 0.8] call towershots_fnc_shot;

        // do the clamps grip something? The mast's axis is 30 cm behind the cabinet's middle (parts.py)
        if (_cabinet getVariable ["acrex_housings_mounting", ""] == "mast") then {
            private _low = [0.2, 0.12] select (_racks == 1);
            private _boxHeight = [0.52 + 0.3 * (_racks - 1), 0.6] select (_racks == 1);
            {
                private _clamp = _cabinet modelToWorld [0, -0.3, 0.1 + _x];
                private _name = format ["%1_clamp%2", _class, _forEachIndex + 1];
                [_cam, _name + "_side", _clamp vectorAdd (_side vectorMultiply 0.8) vectorAdd (_fwd vectorMultiply -0.25) vectorAdd [0, 0, 0.1], _clamp, 0.8] call towershots_fnc_shot;
                [_cam, _name + "_back", _clamp vectorAdd (_fwd vectorMultiply -0.9) vectorAdd [0, 0, 0.1], _clamp, 0.8] call towershots_fnc_shot;
                [_cam, _name + "_above", _clamp vectorAdd (_fwd vectorMultiply -0.45) vectorAdd (_side vectorMultiply -0.3) vectorAdd [0, 0, 0.55], _clamp, 0.8] call towershots_fnc_shot;
            } forEach [_low, _boxHeight - _low];
        };

        deleteVehicle _cabinet;
        deleteVehicle _tower;
        uiSleep 0.3;
    } forEach TOWERS;

    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;

    ["done", "true"] call towershots_fnc_log;
    // flag for init3DEN.sqf: the editor quits the game once the preview has ended
    uiNamespace setVariable ["towershots_done", true];
    endMission "END1";
    uiSleep 10;
    forceEnd;
};
