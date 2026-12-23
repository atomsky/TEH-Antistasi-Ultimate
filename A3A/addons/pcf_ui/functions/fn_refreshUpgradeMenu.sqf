#include "..\script_component.hpp"

params ["_menuGroup"];

if (isNull _menuGroup) exitWith {};

private _marker = _menuGroup getVariable ["A3UE_PCF_upgradeMarker", ""];
if (_marker isEqualTo "") exitWith {};

private _resourceLevels = missionNamespace getVariable ["A3UE_ResourceLevels", []];
private _factoryLevels = missionNamespace getVariable ["A3UE_FactoryLevels", []];
private _resourceTotal = 0;
{ if (sidesX getVariable [_x select 0, sideUnknown] == teamPlayer) then { _resourceTotal = _resourceTotal + (_x select 1); }; } forEach _resourceLevels;
private _factoryTotal = 0;
{ if (sidesX getVariable [_x select 0, sideUnknown] == teamPlayer) then { _factoryTotal = _factoryTotal + (_x select 1); }; } forEach _factoryLevels;

private _ownedFactories = { (sidesX getVariable [_x, sideUnknown] isEqualTo teamPlayer) && !(_x in destroyedSites) } count factories;
private _factoryUpgradeBoost = _factoryTotal * 0.25;
private _totalMultiplier = 1 + (_ownedFactories * 0.25) + _factoryUpgradeBoost;
private _upgradeBonusIncome = (300 * _resourceTotal) * _totalMultiplier;

private _isResource = _marker in resourcesX;
private _variablePrefix = if (_isResource) then { "A3UE_Resource" } else { "A3UE_Factory" };
private _currentLevel = missionNamespace getVariable [format ["%1UpgradeLevel_%2", _variablePrefix, _marker], 0];
private _maxLevel = PCF_ResourceUpgradeMaxLevel;
private _upgradeCost = [_currentLevel] call A3UE_PCF_fnc_getUpgradeCost;
private _currencySymbol = (missionNamespace getVariable ["A3A_faction_civ", createHashMap]) getOrDefault ["currencySymbol", "$"];

private _costOrMax = if (_currentLevel >= _maxLevel) then {
    format ["<t color='#00FF00'>%1</t>", localize "STR_a3ue_pcf_mrkMenu_maxedOut"]
} else {
    format ["%1: <t color='#85bb65'>%2%3</t>", localize "STR_a3ue_pcf_mrkMenu_cost", _currencySymbol, _upgradeCost]
};

private _information = _menuGroup getVariable ["A3UE_PCF_informationControl", controlNull];
if (!isNull _information) then {
    _information ctrlSetStructuredText parseText format [
        "<t size='0.80' color='#FFFFFF'>%1: <t color='#FFD700'>%2 / %3</t> | %4<br/><t color='#AAAAAA'>%5: <t color='#FFFFFF'>%6 %7</t> / <t color='#FFFFFF'>%8 %9</t><br/>%10: <t color='#FFD700'>x%11</t> <t color='#888888' size='0.75'>(+%12x %13)</t><br/>%14: <t color='#85bb65'>+%15%16 / %17</t></t></t>",
        localize "STR_a3ue_pcf_mrkMenu_level", _currentLevel, _maxLevel, _costOrMax,
        localize "STR_a3ue_pcf_mrkMenu_totalUpgrades", _resourceTotal, localize "STR_a3ue_pcf_mrkMenu_resShort", _factoryTotal, localize "STR_a3ue_pcf_mrkMenu_facShort",
        localize "STR_a3ue_pcf_mrkMenu_incomeMultiplier", _totalMultiplier toFixed 2, _factoryUpgradeBoost toFixed 2, localize "STR_a3ue_pcf_mrkMenu_fromUpgrades",
        localize "STR_a3ue_pcf_mrkMenu_upgradeBonusIncome", _currencySymbol, _upgradeBonusIncome toFixed 0, localize "STR_a3ue_pcf_mrkMenu_perTick"
    ];
};

private _upgrade = _menuGroup getVariable ["A3UE_PCF_upgradeControl", controlNull];
if (!isNull _upgrade) then {
    _upgrade ctrlSetText (if (_currentLevel >= _maxLevel) then { localize "STR_a3ue_pcf_mrkMenu_btnMaxed" } else { localize "STR_a3ue_pcf_mrkMenu_btnUpgrade" });
    _upgrade ctrlEnable (_currentLevel < _maxLevel);
};
