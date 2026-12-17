#include "..\script_component.hpp"

/*
* Author: Zorn
* Puts the radio models of a housing where its memory points say.
*
* Arguments:
* 0: Housing <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_housing] call acrex_housings_fnc_placeRadio
*
* Public: No
*/

params ["_housing"];

// a cabinet on its own post is higher, the slots' memory points don't move with it
private _lift = [0, getNumber (configOf _housing >> QGVAR(postLift))] select (_housing getVariable [QGVAR(mounting), ""] == "post");

{
    _y getVariable [QGVAR(place), []] params ["_point", "_front", "_up", "_panel"];

    // the slot: where the middle of the radio's front goes, where its front and its top point
    private _slotPos = _housing selectionPosition [_point, "Memory"];
    private _slotFront = vectorNormalized ((_housing selectionPosition [_point + "_dir", "Memory"]) vectorDiff _slotPos);
    private _slotUp = vectorNormalized ((_housing selectionPosition [_point + "_up", "Memory"]) vectorDiff _slotPos);
    private _slotSide = _slotFront vectorCrossProduct _slotUp;
    private _side = _front vectorCrossProduct _up;

    // turns a direction of the radio's model into one of the housing's
    private _fnc_turn = {
        params ["_vector"];
        ((_slotFront vectorMultiply (_vector vectorDotProduct _front))
            vectorAdd (_slotUp vectorMultiply (_vector vectorDotProduct _up)))
            vectorAdd (_slotSide vectorMultiply (_vector vectorDotProduct _side))
    };
    private _position = (_slotPos vectorDiff ([_panel] call _fnc_turn)) vectorAdd [0, 0, _lift];
    private _dirAndUp = [[[0, 1, 0]] call _fnc_turn, [[0, 0, 1]] call _fnc_turn];

    if (is3DEN) then {
        // nothing moves attached objects along in the editor
        _y setPosWorld (_housing modelToWorldWorld _position);
        _y setVectorDirAndUp (_dirAndUp apply { _housing vectorModelToWorld _x });
    } else {
        _y attachTo [_housing, _position];
        _y setVectorDirAndUp _dirAndUp;
    };
} forEach (_housing getVariable [QGVAR(radioModels), createHashMap]);
