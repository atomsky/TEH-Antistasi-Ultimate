#include "..\script_component.hpp"

params ["_success", ["_message", "", [""]]];

private _display = uiNamespace getVariable ["A3A_ultimate_mapDisplay", displayNull];
if (isNull _display) exitWith {
    if (!_success && { _message isNotEqualTo "" }) then {
        [localize "STR_a3ue_pcf_mrkMenu_assetUpgradeTitle", _message] call A3A_fnc_customHint;
    };
};

private _menuGroup = _display getVariable ["A3U_mrkMenu_grp", controlNull];
if (isNull _menuGroup || { isNil { _menuGroup getVariable "A3UE_PCF_upgradeMarker" } }) exitWith {
    if (!_success && { _message isNotEqualTo "" }) then {
        [localize "STR_a3ue_pcf_mrkMenu_assetUpgradeTitle", _message] call A3A_fnc_customHint;
    };
};

private _status = _menuGroup getVariable ["A3UE_PCF_statusControl", controlNull];
if (!isNull _status) then {
    _status ctrlSetStructuredText parseText format [
        "<t size='0.80' color='%1' align='center'>%2</t>",
        if (_success) then { "#00FF00" } else { "#FF4444" },
        _message
    ];
};

if (_success) then {
    [_menuGroup] call A3UE_PCF_fnc_refreshUpgradeMenu;
} else {
    playSound "FD_CP_Not_Clear_F";
};
