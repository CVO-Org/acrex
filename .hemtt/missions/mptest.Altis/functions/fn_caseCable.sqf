/*
* Author: Zorn
* The cable of a portable relay case, as this machine sees it: where the rope starts and ends and how loose it hangs. Part of
* mptest_fnc_scenarioCase. The ends alone don't show a rope that the game doesn't move (straight line) or that isn't held at
* its end, so this also looks at its segments.
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Ground spike <OBJECT>
*
* Return Value:
* [cable ends, ropes, end at the ground spike [m above its foot, m beside its rod], end at the case [m from its antenna socket,
*  m above the ground, 1 if it is attached to the case], rope's ends [m from the cable end in the case, m from the one at the ground spike], rope's
*  shape [segments, m from the first one to the cable end in the case, m from the last one to the one at the ground spike, m its
*  way is longer than the straight one, m it hangs below the straight line at most, m of the straight line], length of the rope,
*  net ID and ASL position of the end in the case] <ARRAY>; -1 for what isn't there
*
* Example:
* [_case, _gsa] call mptest_fnc_caseCable;
*
* Public: No
*/

params ["_case", "_gsa"];

private _ends = allMissionObjects "acre_sys_core_connectorHelper";
private _ropes = [];
{ { _ropes pushBackUnique _x } forEach (ropes _x) } forEach _ends;

// the one at the ground spike is attached to it, the one at the case is only placed there at first and attached 3 s later
private _atSpike = if ( isNull _gsa ) then { objNull } else { _ends param [_ends findIf { attachedTo _x isEqualTo _gsa }, objNull] };
private _others = _ends - [_atSpike];
private _atCase = _others param [0, objNull];
// the socket ANT 1 from the foot of the case, fixed values (measured in singleplayer): the addon reads the memory point on the
// server, so a server that doesn't know it shows here
private _socket = (getPosASL _case) vectorAdd (_case vectorModelToWorld [0.27, -0.032, 0.262]);

private _spikeEnd = [-1, -1];
if !( isNull _atSpike ) then {
    private _mast = _gsa isKindOf "vhf30108Item";
    private _centre = getPosWorld _gsa;
    private _up = vectorUp _gsa;
    private _pos = (getPosWorld _atSpike) vectorDiff _centre;
    // the rod, not getPosASL: the model with mast stands 16 cm beside the middle that the game uses. Fixed values, measured with
    // selectionPosition ["Spike", 1, "BoundingBox"]: a dedicated server doesn't know them, a client only once it has seen the model
    private _rod = (_gsa modelToWorldWorld ([[0, 0, 0], [-0.161, 0.026, 0]] select _mast)) vectorDiff _centre;
    // along the rod, so a ground spike that leans with the slope counts like an upright one. The middle of the model is this
    // high above its foot (measured with getPosWorld and getPosASL of an upright one)
    private _height = _pos vectorDotProduct _up;
    private _beside = _pos vectorDiff _rod;
    _spikeEnd = [_height + ([0, 3.375] select _mast), vectorMagnitude (_beside vectorDiff (_up vectorMultiply (_beside vectorDotProduct _up)))];
};
private _caseEnd = [-1, -1, -1];
private _casePos = [];
if ( !isNull _atCase && { !isNull _case } ) then {
    _casePos = getPosWorld _atCase;
    _caseEnd = [_casePos vectorDistance _socket, (_casePos select 2) - getTerrainHeightASL _casePos, parseNumber (attachedTo _atCase isEqualTo _case)];
};

private _ropeEnds = [-1, -1];
private _shape = [0, -1, -1, -1, -1, -1];
private _length = -1;
private _rope = _ropes param [0, objNull];
if ( !isNull _rope && { !isNull _atSpike } && { !isNull _atCase } ) then {
    _length = ropeLength _rope;
    private _from = getPosWorld _atCase;
    private _to = getPosWorld _atSpike;

    private _positions = (ropeEndPosition _rope) apply { AGLToASL _x };
    if ( count _positions == 2 ) then { _ropeEnds = [(_positions select 0) vectorDistance _from, (_positions select 1) vectorDistance _to] };

    private _segments = (ropeSegments _rope) apply { getPosWorld _x };
    if ( count _segments > 2 ) then {
        private _points = [_from] + _segments + [_to];
        private _flat = (_from distance2D _to) max 0.01;
        private _way = 0;
        private _sag = 0;
        for "_i" from 1 to (count _points - 1) do {
            private _point = _points select _i;
            _way = _way + (_point vectorDistance (_points select (_i - 1)));
            private _part = ((_from distance2D _point) / _flat) min 1;
            _sag = _sag max ((_from select 2) + _part * ((_to select 2) - (_from select 2)) - (_point select 2));
        };
        _shape = [count _segments, (_segments select 0) vectorDistance _from, (_segments select -1) vectorDistance _to, _way - (_from vectorDistance _to), _sag, _from vectorDistance _to];
    };
};

[count _ends, count _ropes, _spikeEnd, _caseEnd, _ropeEnds, _shape, _length, netId _atCase, _casePos]
