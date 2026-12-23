#include "..\script_component.hpp"

params ["_saveData"];

if (PCF_EnableResourceUpgrade) then {
    Info("PCF: Loading Resource and Factory Upgrade data");

    private _upgradeData = _saveData get "A3UE_PCF_resourceFactoryUpgrades";

    if (isNil "_upgradeData") then {
        ["A3UE_ResourceLevels"] call A3A_fnc_getStatVariable;
        ["A3UE_FactoryLevels"] call A3A_fnc_getStatVariable;
        ["A3UE_TotalRebelResourceUpgrades"] call A3A_fnc_getStatVariable;
        ["A3UE_TotalRebelFactoryUpgrades"] call A3A_fnc_getStatVariable;
        ["A3UE_TotalRebelUpgrades"] call A3A_fnc_getStatVariable;

        _upgradeData = [
            missionNamespace getVariable ["A3UE_ResourceLevels", []],
            missionNamespace getVariable ["A3UE_FactoryLevels", []],
            missionNamespace getVariable ["A3UE_TotalRebelResourceUpgrades", 0],
            missionNamespace getVariable ["A3UE_TotalRebelFactoryUpgrades", 0],
            missionNamespace getVariable ["A3UE_TotalRebelUpgrades", 0]
        ];
    };

    private _maxLevel = PCF_ResourceUpgradeMaxLevel;
    private _clampedSites = 0;
    private _savedResourceLevels = _upgradeData param [0, []];
    private _loadedResourceLevels = [];
    private _totalRes = 0;
    if (_savedResourceLevels isEqualType []) then {
        {
            _x params ["_markerName", "_level"];
            private _cappedLevel = _level min _maxLevel;
            if (_cappedLevel < _level) then { _clampedSites = _clampedSites + 1 };
            _loadedResourceLevels pushBack [_markerName, _cappedLevel];
            missionNamespace setVariable [format ["A3UE_ResourceUpgradeLevel_%1", _markerName], _cappedLevel, true];
            _totalRes = _totalRes + _cappedLevel;
        } forEach _savedResourceLevels;
        Info_1("PCF: Restored %1 resource upgrade levels from main array", count _loadedResourceLevels);
    };

    private _savedFactoryLevels = _upgradeData param [1, []];
    private _loadedFactoryLevels = [];
    private _totalFac = 0;
    if (_savedFactoryLevels isEqualType []) then {
        {
            _x params ["_markerName", "_level"];
            private _cappedLevel = _level min _maxLevel;
            if (_cappedLevel < _level) then { _clampedSites = _clampedSites + 1 };
            _loadedFactoryLevels pushBack [_markerName, _cappedLevel];
            missionNamespace setVariable [format ["A3UE_FactoryUpgradeLevel_%1", _markerName], _cappedLevel, true];
            _totalFac = _totalFac + _cappedLevel;
        } forEach _savedFactoryLevels;
        Info_1("PCF: Restored %1 factory upgrade levels from main array", count _loadedFactoryLevels);
    };

    if (_clampedSites > 0) then {
        Info_2("PCF: Clamped %1 site upgrade levels to configured maximum %2", _clampedSites, _maxLevel);
    };

    missionNamespace setVariable ["A3UE_ResourceLevels", _loadedResourceLevels, true];
    missionNamespace setVariable ["A3UE_FactoryLevels", _loadedFactoryLevels, true];
    // Marker ownership is restored later; serverInitDone reconciles these saved counters.
    missionNamespace setVariable ["A3UE_TotalRebelResourceUpgrades", _upgradeData param [2, _totalRes], true];
    missionNamespace setVariable ["A3UE_TotalRebelFactoryUpgrades", _upgradeData param [3, _totalFac], true];
    missionNamespace setVariable ["A3UE_TotalRebelUpgrades", _upgradeData param [4, _totalRes + _totalFac], true];

    Info("PCF: Resource and Factory Upgrade data loaded successfully");
} else {
    Info("PCF: Resource and Factory Upgrades disabled, skipping load");
};
