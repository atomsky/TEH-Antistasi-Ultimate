#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()

if (!canSuspend) exitWith { _this spawn A3A_fnc_FIAskillAdd };

private _title = format [localize "STR_notifiers_skill_header", FactionGet(reb, "name")];
if (player != theBoss) exitWith {
    ["STR_notifiers_skill_add_error_no_commander"] call A3A_fnc_rebelTrainingFeedback;
};

private _level = skillFIA;
(call A3A_fnc_rebelTrainingQuote) params ["_price", "_cash", "_cap"];
if (_level >= _cap) exitWith {
    ["STR_notifiers_skill_add_error_max"] call A3A_fnc_rebelTrainingFeedback;
};

private _currency = A3A_faction_civ get "currencySymbol";
private _message = format [localize "STR_TEH_TRAINING_CONFIRM", _cash, _currency, _price - _cash];
if !([_message, _title, true, true] call BIS_fnc_guiMessage) exitWith {
    ["STR_notifiers_skill_cancelled"] call A3A_fnc_rebelTrainingFeedback;
};

[player, _level, _cash] remoteExecCall ["A3A_fnc_rebelTrainingUpgrade", 2];
