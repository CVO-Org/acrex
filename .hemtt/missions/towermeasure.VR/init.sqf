// Measures where the relay cabinet can stand on towers (addons\relay_towers\CfgTowers.hpp).
// Takes every public Land_* class with a ladder that ends at least MIN_HEIGHT above the ground, one model once, and looks
// for a free, flat spot near the ladder's top. The RPT gets "[acrex][towermeasure] ..." lines:
//   tower|<class>|<model>|<ladders>|<height of the model>
//   spot|<class>|<model>|<cabinetPosition>|<cabinetDir>|<height above the tower's position>|<distance to the ladder>|<try>
//                                  try 0: with air around the cabinet, 1: just enough room
//   none|<class>|<model>          no spot found: then also
//   floor|<class>|<ladder's height>|<y>|<heights of the floor along x, relative to the ladder's end, x for none>
//                                  and pictures <class>_look0..3 of the ladder's end from four sides, _top from above
//   shot|<name>|true              pictures in Screenshots\acrex_towers: <class>_front, _near and _far
//   done|true
// The spots are proposals: look at the pictures before one goes into CfgTowers.hpp.

if !( hasInterface ) exitWith {};

#define FOLDER ("acrex_towers" + toString [92])
#define MIN_HEIGHT 6
// looked at around a ladder's top, in metres
#define REACH 3.5
#define STEP 0.25
#define HEIGHT 1.35
// half the cabinet's width and depth, and the free room in front of its door: first with a little air, then just enough
// (the cabinet is 0.56 x 0.42 m)
#define TRIES [[0.36, 0.30, 0.75], [0.29, 0.22, 0.50]]
// only these classes, [] for every tower
#define ONLY [ \
    "Land_TTowerBig_1_F", "Land_TTowerBig_2_F", "Land_Airport_Tower_F", "Land_Airport_01_controlTower_F", \
    "Land_ControlTower_02_F", "Land_LightHouse_F", "Land_Lighthouse_03_green_F", "Land_Lighthouse_03_red_F", \
    "Land_ReservoirTower_F", "Land_SM_01_reservoirTower_F", "Land_spp_Tower_F", "Land_Sawmill_01_illuminati_tower_F", \
    "Land_Crane_F", "Land_SCF_01_chimney_F", "Land_Smokestack_01_F", "Land_Smokestack_01_factory_F", "Land_Smokestack_02_F" \
]

towermeasure_fnc_log = { diag_log text ("[acrex][towermeasure] " + (_this joinString "|")); };

towermeasure_fnc_shot = {
    params ["_cam", "_name", "_from", "_to", "_fov"];
    _cam camSetPos _from;
    _cam camSetTarget _to;
    _cam camSetFov _fov;
    _cam camCommit 0;
    uiSleep 0.8;
    private _ok = screenshot (FOLDER + _name + ".png");
    private _frame = diag_frameNo;
    waitUntil { diag_frameNo > _frame + 2 };
    ["shot", _name, str _ok] call towermeasure_fnc_log;
};

// height ASL of the first floor below a point, -1 without a flat one. The roadway LOD is what players walk on: the grating
// of the radio towers is missing in the geometry LOD
towermeasure_fnc_floor = {
    params ["_x0", "_y0", "_top", "_depth"];
    private _hits = lineIntersectsSurfaces [[_x0, _y0, _top], [_x0, _y0, _top - _depth], objNull, objNull, true, 1, "ROADWAY", "GEOM"];
    if (_hits isEqualTo []) exitWith { -1 };
    (_hits select 0) params ["_pos", "_normal"];
    [-1, _pos select 2] select (_normal select 2 > 0.95)
};

towermeasure_fnc_blocked = {
    params ["_from", "_to"];
    lineIntersectsSurfaces [_from, _to, objNull, objNull, true, 1, "GEOM", "NONE"] isNotEqualTo []
};

// best spot near a ladder's top: [] or [score, position ASL, direction, distance to the ladder]
towermeasure_fnc_spot = {
    params ["_tower", "_ladderTop", "_room"];
    _room params ["_halfW", "_halfD", "_front"];
    _ladderTop params ["_lx", "_ly", "_lz"];
    private _best = [];
    for "_dx" from -REACH to REACH step STEP do {
        for "_dy" from -REACH to REACH step STEP do {
            private _x0 = _lx + _dx;
            private _y0 = _ly + _dy;
            private _z = [_x0, _y0, _lz + 1.5, 4] call towermeasure_fnc_floor;
            if (_z < 0 || { _dx * _dx + _dy * _dy < 0.8 }) then { continue };
            {
                private _dir = _x;
                private _fwd = [sin _dir, cos _dir, 0];
                private _side = [cos _dir, -sin _dir, 0];
                private _base = [_x0, _y0, _z];
                // floor under the corners, and under a person in front of the door
                private _floorOk = [[-1, -1], [1, -1], [-1, 1], [1, 1], [0, 1 + _front / 2 / _halfD], [0, 1 + _front / _halfD]] findIf {
                    _x params ["_s", "_f"];
                    private _p = (_base vectorAdd (_side vectorMultiply (_s * _halfW))) vectorAdd (_fwd vectorMultiply (_f * _halfD));
                    private _h = [_p select 0, _p select 1, _z + 0.3, 0.6] call towermeasure_fnc_floor;
                    _h < 0 || { abs (_h - _z) > 0.06 }
                } == -1;
                if (!_floorOk) then { continue };
                // nothing in the way of the cabinet: a grid of lines through its box, and through the room in front
                private _blocked = false;
                {
                    private _up = _base vectorAdd [0, 0, _x];
                    {
                        private _a = _up vectorAdd (_fwd vectorMultiply _x);
                        if ([_a vectorAdd (_side vectorMultiply -_halfW), _a vectorAdd (_side vectorMultiply _halfW)] call towermeasure_fnc_blocked) exitWith { _blocked = true };
                    } forEach [-_halfD, 0, _halfD, _halfD + _front / 2, _halfD + _front];
                    if (_blocked) exitWith {};
                    {
                        private _a = _up vectorAdd (_side vectorMultiply _x);
                        if ([_a vectorAdd (_fwd vectorMultiply -_halfD), _a vectorAdd (_fwd vectorMultiply (_halfD + _front))] call towermeasure_fnc_blocked) exitWith { _blocked = true };
                    } forEach [-_halfW, 0, _halfW];
                    if (_blocked) exitWith {};
                } forEach [0.15, 0.5, 0.9, HEIGHT];
                if (_blocked) then { continue };
                // the back close to something (railing) or to the platform's edge, and off the ladder
                private _back = _base vectorAdd (_fwd vectorMultiply -_halfD);
                private _behind = _back vectorAdd (_fwd vectorMultiply -0.35);
                private _atEdge = [_back vectorAdd [0, 0, 0.9], _behind vectorAdd [0, 0, 0.9]] call towermeasure_fnc_blocked
                    || { [_behind select 0, _behind select 1, _z + 0.3, 0.6] call towermeasure_fnc_floor < 0 };
                private _distance = sqrt (_dx * _dx + _dy * _dy);
                private _score = (parseNumber _atEdge) * 5 - abs (_distance - 1.8);
                if (_best isEqualTo [] || { _score > _best select 0 }) then { _best = [_score, _base, _dir, _distance] };
            } forEach [0, 45, 90, 135, 180, 225, 270, 315];
        };
    };
    _best
};

[] spawn {
    if ( isClass (configFile >> "CfgPatches" >> "cba_settings") ) then {
        waitUntil { missionNamespace getVariable ["cba_settings_ready", false] };
    };
    waitUntil { !isNull player && { time > 1 } };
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

    private _models = [];
    {
        private _class = configName _x;
        if (ONLY isNotEqualTo [] && { !(_class in ONLY) }) then { continue };
        private _ladders = getArray (_x >> "ladders");
        private _tower = createVehicle [_class, _origin, [], 0, "CAN_COLLIDE"];
        if (isNull _tower) then { continue };
        _tower setDir 0;
        _tower setPosATL _origin;
        uiSleep 0.1;
        private _model = toLowerANSI (getModelInfo _tower select 0);
        private _foot = getPosASL _tower select 2;

        // a ladder's higher end
        private _tops = [];
        {
            private _ends = (_x select [0, 2]) apply { _tower modelToWorldWorld (_tower selectionPosition [_x, "Memory"]) };
            if (count _ends == 2) then {
                _tops pushBack ([_ends select 0, _ends select 1] select (_ends select 1 select 2 > _ends select 0 select 2));
            };
        } forEach (_ladders select { _x isEqualType [] });
        _tops = _tops select { (_x select 2) - _foot >= MIN_HEIGHT };

        if (_model in _models || { _tops isEqualTo [] }) then {
            deleteVehicle _tower;
            uiSleep 0.05;
            continue
        };
        _models pushBack _model;
        ["tower", _class, _model, str (_tops apply { (_x select 2) - _foot }), str ((boundingBoxReal _tower select 1 select 2) - (boundingBoxReal _tower select 0 select 2))] call towermeasure_fnc_log;

        // the highest platform with a spot
        _tops = [_tops, [], { _x select 2 }, "DESCEND"] call BIS_fnc_sortBy;
        private _best = [];
        private _try = -1;
        {
            private _room = _x;
            _try = _forEachIndex;
            {
                _best = [_tower, _x, _room] call towermeasure_fnc_spot;
                if (_best isNotEqualTo []) exitWith {};
            } forEach _tops;
            if (_best isNotEqualTo []) exitWith {};
        } forEach TRIES;

        if (_best isEqualTo []) then {
            ["none", _class, _model] call towermeasure_fnc_log;
            private _top = _tops select 0;
            for "_dy" from -REACH to REACH step STEP do {
                private _row = [];
                for "_dx" from -REACH to REACH step STEP do {
                    private _z = [(_top select 0) + _dx, (_top select 1) + _dy, (_top select 2) + 1.5, 4] call towermeasure_fnc_floor;
                    _row pushBack (if (_z < 0) then { "x" } else { (_z - (_top select 2)) toFixed 1 });
                };
                ["floor", _class, str ((_top select 2) - _foot), _dy toFixed 2, _row joinString " "] call towermeasure_fnc_log;
            };
            private _to = ASLToAGL _top;
            {
                [_cam, format ["%1_look%2", _class, _forEachIndex], _to vectorAdd _x, _to, 0.8] call towermeasure_fnc_shot;
            } forEach [[0, -7, 3], [7, 0, 3], [0, 7, 3], [-7, 0, 3]];
            [_cam, _class + "_top", _to vectorAdd [0.1, 0, 2.2], _to, 1.2] call towermeasure_fnc_shot;
        } else {
            _best params ["", "_spot", "_dir", "_distance"];
            private _inModel = _tower worldToModel ASLToAGL _spot;
            ["spot", _class, _model, str _inModel, str _dir, str ((_spot select 2) - _foot), str _distance, str _try] call towermeasure_fnc_log;

            // put it there the way the module does
            private _cabinet = createVehicle ["acrex_relay_towers_cabinet", [0, 0, 0], [], 0, "CAN_COLLIDE"];
            _cabinet setPosASL (_tower modelToWorldWorld _inModel);
            _cabinet setVectorDirAndUp [_tower vectorModelToWorld [sin _dir, cos _dir, 0], [0, 0, 1]];
            [_cabinet, "sand", "light"] call acrex_housings_fnc_setLook;
            private _to = ASLToAGL (_spot vectorAdd [0, 0, 0.6]);
            private _fwd = [sin _dir, cos _dir, 0];
            private _side = [cos _dir, -sin _dir, 0];
            [_cam, _class + "_front", _to vectorAdd (_fwd vectorMultiply 1.6) vectorAdd [0, 0, 0.6], _to, 1] call towermeasure_fnc_shot;
            [_cam, _class + "_near", (_to vectorAdd (_fwd vectorMultiply 2.2)) vectorAdd (_side vectorMultiply 1.2) vectorAdd [0, 0, 1], _to, 0.9] call towermeasure_fnc_shot;
            [_cam, _class + "_far", (_to vectorAdd (_fwd vectorMultiply 14)) vectorAdd (_side vectorMultiply 9) vectorAdd [0, 0, 7], _to, 0.6] call towermeasure_fnc_shot;
            deleteVehicle _cabinet;
        };
        deleteVehicle _tower;
        uiSleep 0.1;
    } forEach ("
        getNumber (_x >> 'scope') == 2
        && { getArray (_x >> 'ladders') isNotEqualTo [] }
        && { (configName _x select [0, 5]) == 'Land_' }
    " configClasses (configFile >> "CfgVehicles"));

    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;

    ["done", "true"] call towermeasure_fnc_log;
    // flag for init3DEN.sqf: the editor quits the game once the preview has ended
    uiNamespace setVariable ["towermeasure_done", true];
    endMission "END1";
    uiSleep 10;
    forceEnd;
};
