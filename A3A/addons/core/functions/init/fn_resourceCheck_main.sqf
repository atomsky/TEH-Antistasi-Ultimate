#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()
if (!isServer) exitWith {
    Error("Server-only function miscalled");
};


params [["_blackMarketConditions", []], ["_missionChances", [5, 5]]];

if (_blackMarketConditions isEqualTo []) then {
    _blackMarketConditions = call A3A_fnc_resourceCheck_initBM;
};

(call A3A_fnc_resourceCheck_cities) params ["_resAdd", "_hrAdd"];
[_resAdd, _hrAdd] call A3A_fnc_resourceCheck_resources;
[] call A3A_fnc_resourceCheck_misc;
_missionChances = [_missionChances] call A3A_fnc_resourceCheck_missions;
[_blackMarketConditions] call A3A_fnc_resourceCheck_BM;

_missionChances;
