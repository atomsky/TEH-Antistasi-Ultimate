#include "..\..\script_component.hpp"
#include "\x\A3A\addons\gui\dialogues\ids.inc"
#include "\x\A3A\addons\scrt\UILayouts\ids.inc"
FIX_LINE_NUMBERS()

if (!hasInterface || {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};
params ["_messageKey", ["_level", -1], ["_cost", 0]];

private _factionName = FactionGet(reb, "name");
private _title = format [localize "STR_notifiers_skill_header", _factionName];
private _success = _level >= 0;
private _message = if (_success) then {
    format [localize _messageKey, _level, _factionName]
} else {
    format [localize _messageKey, _factionName, _cost, A3A_faction_civ get "currencySymbol"]
};

private _commanderDisplay = findDisplay A3A_IDD_COMMANDER_MENU;
if (isNull _commanderDisplay) then {
    [_title, _message] call A3A_fnc_customHint;
} else {
    private _severity = localize (["STR_notifiers_fail_type", "STR_notifiers_success_type"] select _success);
    [_severity, _title, parseText _message, [30, 15] select _success] spawn SCRT_fnc_ui_showMessage;
};

if (_success) then {
    (call A3A_fnc_rebelTrainingQuote) params ["", "", "_cap"];
    (_commanderDisplay displayCtrl A3A_IDC_COMMANDER_MENU_HQ_REBEL_SKILL_TITLE) ctrlSetText
        format [localize "STR_commander_menu_skill_level_title", _factionName, _level, _cap];
    ((findDisplay A3A_IDD_HQDIALOG) displayCtrl A3A_IDC_FACTIONTRAININGTEXT) ctrlSetText
        format ["%1 / %2", _level, _cap];
};
