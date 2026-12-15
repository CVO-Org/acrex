/*
* Author: Zorn
* The first rack radio of a relay object, "" while ACRE2 has not given it an ID yet.
*
* Arguments:
* Relay object <OBJECT>
*
* Return Value:
* Radio ID <STRING>
*
* Example:
* _tower call mptest_fnc_towerRadio;
*
* Public: No
*/

private _object = _this;
private _relays = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _object };
if ( isNull _object || { _relays isEqualTo [] } ) exitWith { "" };

([_relays select 0] call acrex_relay_fnc_getRelayRadios) param [0, ""]
