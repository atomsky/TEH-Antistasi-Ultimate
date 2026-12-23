#include "..\script_component.hpp"

params [["_currentLevel", 0, [0]]];

if (_currentLevel >= PCF_ResourceUpgradeMaxLevel) exitWith { 0 };

PCF_ResourceUpgradeCost * (1 + 2 * _currentLevel)
