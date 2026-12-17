// Pictures of the connector box (addon relay_towers) at the foot of every known tower, and of a Radio Station Rack connected to one.
// The RPT gets "[acrex][boxshots] ..." lines:
//   box|<class>|<metres from the middle of the tower>|<box [x, y, z] in metres>
//   shot|<name>|true              pictures in Screenshots\acrex_boxshots: <class>_close, _below, _back, _foot; connected_near, _below, _box
//   done|true

if !( hasInterface ) exitWith {};

#define FOLDER ("acrex_boxshots" + toString [92])
#define TOWERS ["Land_TTowerBig_1_F", "Land_TTowerBig_2_F", "Land_TTowerSmall_1_F", "Land_TTowerSmall_2_F", "Land_Communication_F"]

boxshots_fnc_log = { diag_log text ("[acrex][boxshots] " + (_this joinString "|")); };

boxshots_fnc_shot = {
    params ["_cam", "_name", "_from", "_to", "_fov"];
    _cam camSetPos _from;
    _cam camSetTarget _to;
    _cam camSetFov _fov;
    _cam camCommit 0;
    uiSleep 0.8;
    private _ok = screenshot (FOLDER + _name + ".png");
    private _frame = diag_frameNo;
    waitUntil { diag_frameNo > _frame + 2 };
    ["shot", _name, str _ok] call boxshots_fnc_log;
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

    private _fnc_views = {
        params ["_name", "_box", "_tower", "_views"];
        private _middle = ASLToAGL ((getPosASL _box) vectorAdd [0, 0, 0.88]);
        // ahead of the box, and across
        private _out = vectorDir _box;
        private _side = _out vectorCrossProduct [0, 0, 1];
        {
            _x params ["_view", "_ahead", "_aside", "_up", "_aim", "_fov"];
            private _from = _middle vectorAdd (_out vectorMultiply _ahead) vectorAdd (_side vectorMultiply _aside) vectorAdd [0, 0, _up];
            [_cam, _name + "_" + _view, _from, _middle vectorAdd [0, 0, _aim], _fov] call boxshots_fnc_shot;
        } forEach _views;
    };

    {
        private _class = _x;
        private _tower = createVehicle [_class, _origin, [], 0, "CAN_COLLIDE"];
        _tower setDir 0;
        _tower setPosATL _origin;
        uiSleep 0.5;
        private _box = [_tower] call acrex_relay_towers_fnc_addBox;
        (boundingBoxReal _box) params ["_min", "_max"];
        ["box", _class, (_box distance2D _tower) toFixed 1, (_max vectorDiff _min) apply { _x toFixed 2 }] call boxshots_fnc_log;
        uiSleep 1;
        [_class, _box, _tower, [["close", 1.0, 0.55, 0.25, 0, 0.7], ["below", 0.65, 0.3, -0.45, 0, 0.8], ["back", -0.9, 0.7, 0.35, 0, 0.8], ["foot", 5, 3.5, 1.2, 0.6, 0.8]]] call _fnc_views;

        // with a rack, on the last one
        if (_forEachIndex == count TOWERS - 1) then {
            private _racks = [0, 1, 2] apply {
                private _rack = createVehicle ["acrex_stations_desk_station", _box getPos [3, getDir _box - 50 + 50 * _x], [], 0, "CAN_COLLIDE"];
                _rack setVariable ["acrex_racks_start_radio1", "ACRE_PRC152"];
                _rack
            };
            uiSleep 2;
            ["connected", str (_racks apply { [_x, _box] call acrex_racks_fnc_connectServer })] call boxshots_fnc_log;
            uiSleep 5;
            ["connected", _box, _tower, [["near", 4.5, -2.5, 0.8, -0.3, 0.7], ["below", 0.8, -0.35, -0.5, 0, 0.8], ["box", 1.4, 0.7, 0.1, -0.2, 0.8]]] call _fnc_views;
            { deleteVehicle _x } forEach _racks;
        };
        deleteVehicle _box;
        deleteVehicle _tower;
        uiSleep 0.3;
    } forEach TOWERS;

    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;

    ["done", "true"] call boxshots_fnc_log;
    // flag for init3DEN.sqf: the editor quits the game once the preview has ended
    uiNamespace setVariable ["boxshots_done", true];
    endMission "END1";
    uiSleep 10;
    forceEnd;
};
