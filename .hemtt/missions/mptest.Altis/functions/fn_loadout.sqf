/*
* Author: Zorn
* Hands out the test radios and sets the babel languages of the player (client, after start and every respawn):
* AN/PRC-343, AN/PRC-152 and AN/PRC-117F (in a backpack), preset mptest (mptest_fnc_preInit).
* Languages: BLUFOR en, OPFOR ru, the slots "interpreter" (b_8) and Zeus en + ru.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_loadout;
*
* Public: No
*/

if !( hasInterface ) exitWith {};

// radios from before (e.g. the corpse's) go away; ACRE2 gives the new ones their IDs
{ player removeItem _x } forEach ([] call acre_api_fnc_getCurrentRadioList);
{ player removeItems _x } forEach ["ACRE_PRC343", "ACRE_PRC152", "ACRE_PRC117F"];

if ( backpack player isEqualTo "" ) then {
    player addBackpack (["B_Carryall_mcamo", "B_Carryall_ocamo"] select (side group player isEqualTo east));
};

player addItem "ACRE_PRC343";
player addItem "ACRE_PRC152";
player addItemToBackpack "ACRE_PRC117F";

private _languages = call {
    if ( vehicleVarName player in ["b_8", "zeus_1", "zeus_2"] ) exitWith { ["en", "ru"] };
    if ( side group player isEqualTo east ) exitWith { ["ru"] };
    ["en"]
};
_languages call acre_api_fnc_babelSetSpokenLanguages;
mptest_languages = _languages;
