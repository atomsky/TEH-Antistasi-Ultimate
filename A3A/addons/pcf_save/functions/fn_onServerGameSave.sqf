#include "..\script_component.hpp"

params ["_saveData"];

if (PCF_EnableResourceUpgrade) then {
    Info("PCF: Saving Resource and Factory Upgrade data");

    call A3UE_PCF_fnc_recalculateUpgradeTotals;

    private _resourceLevels = missionNamespace getVariable ["A3UE_ResourceLevels", []];
    private _factoryLevels = missionNamespace getVariable ["A3UE_FactoryLevels", []];
    private _totalRebelResourceUpgrades = missionNamespace getVariable ["A3UE_TotalRebelResourceUpgrades", 0];
    private _totalRebelFactoryUpgrades = missionNamespace getVariable ["A3UE_TotalRebelFactoryUpgrades", 0];
    private _totalRebelUpgrades = missionNamespace getVariable ["A3UE_TotalRebelUpgrades", 0];

    _saveData set ["A3UE_PCF_resourceFactoryUpgrades", [
        _resourceLevels,
        _factoryLevels,
        _totalRebelResourceUpgrades,
        _totalRebelFactoryUpgrades,
        _totalRebelUpgrades
    ]];

    Info("PCF: Resource and Factory Upgrade data saved successfully");
};
