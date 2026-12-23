#include "..\script_component.hpp"

if (!isServer) exitWith {};

private _saveHandler = ["A3A_event_serverGameSave", {
    _this call A3UE_PCF_fnc_onServerGameSave;
}] call CBA_fnc_addEventHandler;

private _loadHandler = ["A3A_event_serverGameLoad", {
    _this call A3UE_PCF_fnc_onServerGameLoad;
}] call CBA_fnc_addEventHandler;

private _initHandler = ["A3A_event_serverInitDone", {
    if (PCF_EnableResourceUpgrade) then {
        call A3UE_PCF_fnc_recalculateUpgradeTotals;
    };
}] call CBA_fnc_addEventHandler;

diag_log format ["PCF: Upgrade event handlers registered (save: %1, load: %2, init: %3)", _saveHandler, _loadHandler, _initHandler];
