#include "..\script_component.hpp"

if (!isServer) exitWith { [0, 0, 0] };

private _resourceTotal = 0;
{
    _x params ["_markerName", "_level"];
    if (sidesX getVariable [_markerName, sideUnknown] == teamPlayer) then {
        _resourceTotal = _resourceTotal + _level;
    };
} forEach (missionNamespace getVariable ["A3UE_ResourceLevels", []]);

private _factoryTotal = 0;
{
    _x params ["_markerName", "_level"];
    if (sidesX getVariable [_markerName, sideUnknown] == teamPlayer) then {
        _factoryTotal = _factoryTotal + _level;
    };
} forEach (missionNamespace getVariable ["A3UE_FactoryLevels", []]);

private _total = _resourceTotal + _factoryTotal;
private _previousTotal = missionNamespace getVariable ["A3UE_TotalRebelUpgrades", 0];

if ((missionNamespace getVariable ["A3UE_TotalRebelResourceUpgrades", 0]) != _resourceTotal) then {
    missionNamespace setVariable ["A3UE_TotalRebelResourceUpgrades", _resourceTotal, true];
};
if ((missionNamespace getVariable ["A3UE_TotalRebelFactoryUpgrades", 0]) != _factoryTotal) then {
    missionNamespace setVariable ["A3UE_TotalRebelFactoryUpgrades", _factoryTotal, true];
};
if (_previousTotal != _total) then {
    missionNamespace setVariable ["A3UE_TotalRebelUpgrades", _total, true];
    Info_2("PCF: Corrected owned upgrade total from %1 to %2", _previousTotal, _total);
};

[_resourceTotal, _factoryTotal, _total]
