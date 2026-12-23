params ["_building"];

if !(_building isKindOf "Land_Scaffolding_New_F") exitWith {};

[_building, [
    localize "STR_TEH_ACTION_ALIGN_PLATFORMS",
    {
        params ["_target"];
        [_target] call A3A_fnc_alignPlatforms;
    },
    nil, 4, false, true, "",
    "isPlayer _this && {isNull objectParent _this}",
    10
]] remoteExec ["addAction", 0, _building];
