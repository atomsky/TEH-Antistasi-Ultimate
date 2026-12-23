#include "..\script_component.hpp"

params ["_marker", "_player"];

if ((_marker find "Dum") isEqualTo 0) then {
    _marker = _marker select [3];
};

private _display = uiNamespace getVariable ["A3A_ultimate_mapDisplay", displayNull];
if (isNull _display) exitWith {};

private _previousGroup = _display getVariable ["A3U_mrkMenu_grp", controlNull];
if (isNull _previousGroup) exitWith {};

private _position = ctrlPosition _previousGroup;
private _width = _position # 2;
private _height = 0.2 * safeZoneH;
private _x = _position # 0;
private _y = _position # 1;
private _maxX = safeZoneX + safeZoneW - _width - (2 * pixelW);
private _maxY = safeZoneY + safeZoneH - _height - (2 * pixelH);

_x = (_x max (safeZoneX + (2 * pixelW))) min _maxX;
_y = (_y max (safeZoneY + (2 * pixelH))) min _maxY;

ctrlDelete _previousGroup;

private _menuGroup = _display ctrlCreate ["RscControlsGroupNoScrollbars", -1];
_menuGroup ctrlSetPosition [_x, _y, _width, _height];
_menuGroup ctrlCommit 0;

_display setVariable ["A3U_mrkMenu_grp", _menuGroup];
_display setVariable ["A3U_mrkMenu_marker", _marker];
_display setVariable ["A3U_mrkMenu_markerOrig", _marker];
_menuGroup setVariable ["A3UE_PCF_upgradeMarker", _marker];
_menuGroup setVariable ["A3UE_PCF_upgradePlayer", _player];

private _background = _display ctrlCreate ["RscText", -1, _menuGroup];
_background ctrlSetPosition [0, 0, _width, _height];
_background ctrlSetBackgroundColor [0, 0, 0, 0.55];
_background ctrlCommit 0;

private _titleBackground = _display ctrlCreate ["RscText", -1, _menuGroup];
_titleBackground ctrlSetPosition [0, 0, _width, 0.028 * safeZoneH];
_titleBackground ctrlSetBackgroundColor [
    profileNamespace getVariable ["GUI_BCG_RGB_R", 0.376],
    profileNamespace getVariable ["GUI_BCG_RGB_G", 0.125],
    profileNamespace getVariable ["GUI_BCG_RGB_B", 0.043],
    1
];
_titleBackground ctrlCommit 0;

private _title = _display ctrlCreate ["RscStructuredText", -1, _menuGroup];
_title ctrlSetPosition [0.006 * safeZoneW, 0.003 * safeZoneH, _width - (0.012 * safeZoneW), 0.024 * safeZoneH];
_title ctrlSetStructuredText parseText format ["<t font='RobotoCondensedBold' color='#FFFFFF'>%1: %2</t>", localize "STR_a3ue_pcf_mrkMenu_assetUpgradeTitle", [_marker] call A3A_fnc_localizar];
_title ctrlCommit 0;

private _information = _display ctrlCreate ["RscStructuredText", -1, _menuGroup];
_information ctrlSetPosition [0.006 * safeZoneW, 0.034 * safeZoneH, _width - (0.012 * safeZoneW), 0.09 * safeZoneH];
_information ctrlCommit 0;

private _status = _display ctrlCreate ["RscStructuredText", -1, _menuGroup];
_status ctrlSetPosition [0.006 * safeZoneW, 0.128 * safeZoneH, _width - (0.012 * safeZoneW), 0.026 * safeZoneH];
_status ctrlCommit 0;

private _buttonY = 0.162 * safeZoneH;
private _buttonGap = 0.004 * safeZoneW;
private _buttonWidth = (_width - (0.012 * safeZoneW) - _buttonGap) / 2;

private _upgrade = _display ctrlCreate ["A3U_RscContextButton", -1, _menuGroup];
_upgrade ctrlSetPosition [0.006 * safeZoneW, _buttonY, _buttonWidth, 0.03 * safeZoneH];
_upgrade ctrlAddEventHandler ["ButtonClick", {
    params ["_control"];
    private _menuGroup = ctrlParentControlsGroup _control;
    private _marker = _menuGroup getVariable ["A3UE_PCF_upgradeMarker", ""];
    private _player = _menuGroup getVariable ["A3UE_PCF_upgradePlayer", player];
    if (_marker isEqualTo "") exitWith {};
    [_marker, _player] remoteExecCall ["A3A_fnc_upgradeSite", 2];
}];
_upgrade ctrlCommit 0;

private _close = _display ctrlCreate ["A3U_RscContextButton", -1, _menuGroup];
_close ctrlSetPosition [0.006 * safeZoneW + _buttonWidth + _buttonGap, _buttonY, _buttonWidth, 0.03 * safeZoneH];
_close ctrlSetText localize "STR_antistasi_dialogs_hq_button_close_text";
_close ctrlAddEventHandler ["ButtonClick", {
    [] call A3A_ultimate_dynamic_hover_menu_fnc_closeContextMenu;
}];
_close ctrlCommit 0;

_menuGroup setVariable ["A3UE_PCF_informationControl", _information];
_menuGroup setVariable ["A3UE_PCF_statusControl", _status];
_menuGroup setVariable ["A3UE_PCF_upgradeControl", _upgrade];

[_menuGroup] call A3UE_PCF_fnc_refreshUpgradeMenu;
