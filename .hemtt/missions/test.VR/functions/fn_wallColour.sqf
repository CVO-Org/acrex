/*
* Author: Zorn
* Gives the walls of test V06 their next colour: white, sand, dark, and white again.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_wallColour;
*
* Public: No
*/

private _colours = [
    "#(argb,8,8,3)color(1,1,1,1,co)",
    "#(argb,8,8,3)color(0.76,0.7,0.5,1,co)",
    "#(argb,8,8,3)color(0.03,0.03,0.03,1,co)"
];
mptest_wallColour = (mptest_wallColour + 1) % count _colours;
{ _x setObjectTexture [0, _colours select mptest_wallColour] } forEach mptest_sceneObjects;
