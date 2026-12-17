#include "..\script_component.hpp"

/*
* Author: Zorn
* The quality of a way over relays: each relay costs a share of the quality that is left (CBA setting "Signal loss per relay").
* Only the quality, which decides how it sounds: the signal strength in dBm stays that of the weakest section, as the squelch of a
* radio would cut off a weak transmission otherwise.
*
* Arguments:
* 0: Quality of the weakest section, 0 to 1 <NUMBER>
* 1: Number of relays on the way, 0 for the direct signal <NUMBER>
* 2: Share each relay costs, 0 to 1 <NUMBER> (default: the setting)
*
* Return Value:
* Quality <NUMBER>
*
* Example:
* [1, 2] call acrex_relay_fnc_applyLoss // 0.7225 with 15 %
*
* Public: No
*/

params ["_quality", "_relays", ["_loss", SET(loss) / 100]];

_quality * (1 - _loss) ^ _relays
