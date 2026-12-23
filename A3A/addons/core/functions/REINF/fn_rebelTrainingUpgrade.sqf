#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()

if (!isServer || {isNil "serverInitDone"}) exitWith { false };

params [["_requester", objNull, [objNull]], ["_quotedLevel", -1, [0]], ["_quotedCash", -1, [0]]];
private _automatic = !isRemoteExecuted && {isNull _requester};
if (!_automatic && {
    isNull _requester || {!isPlayer _requester} || {_requester != theBoss} ||
    {isRemoteExecuted && {remoteExecutedOwner != owner _requester}}
}) exitWith { false };

private _failure = "";
private _upgraded = false;
private _newLevel = 0;
private _cash = 0;
isNil {
    (call A3A_fnc_rebelTrainingQuote) params ["_price", "_cashNeeded", "_cap"];
    _cash = _cashNeeded;
    if (skillFIA >= _cap) exitWith { _failure = "STR_notifiers_skill_add_error_max" };
    if (_automatic && {_cash > 0}) exitWith {};
    if (!_automatic && {skillFIA != _quotedLevel || {_cash > _quotedCash} || {_cash > 0 && {resourcesIsChanging}}}) exitWith {
        _failure = "STR_TEH_PURCHASE_RETRY";
    };
    if (_cash > 0 && {server getVariable ["resourcesFIA", 0] < _cash}) exitWith {
        _failure = "STR_notifiers_skill_add_no_money";
    };

    if (_cash > 0) then {
        [0, -_cash] call A3A_fnc_resourcesFIA;
    };
    TEH_trainingCredits = (TEH_trainingCredits - (_price - _cash)) max 0;
    skillFIA = skillFIA + 1;
    _newLevel = skillFIA;
    {
        private _cost = server getVariable _x;
        server setVariable [_x, round (_cost + _cost * (_newLevel / 840)), true];
    } forEach FactionGet(reb,"unitsSoldiers");
    publicVariable "TEH_trainingCredits";
    publicVariable "skillFIA";
    _upgraded = true;
};

if (_upgraded) exitWith {
    ["STR_notifiers_skill_success", _newLevel] remoteExecCall ["A3A_fnc_rebelTrainingFeedback", if (_automatic) then {[teamPlayer, civilian]} else {_requester}];
    [] spawn A3A_fnc_statistics;
    true
};
if (!_automatic && {_failure != ""}) then {
    [_failure, -1, _cash] remoteExecCall ["A3A_fnc_rebelTrainingFeedback", _requester];
};
false
