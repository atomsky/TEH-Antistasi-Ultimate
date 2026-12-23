#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()
if (!isServer) exitWith {
    Error("Server-only function miscalled");
};

params ["_resAdd", "_hrAdd"];

if (isNil "factories") then { factories = [] };

private _workingFactories = factories select {sidesX getVariable [_x, sideUnknown] == teamPlayer && {!(_x in destroyedSites)}};
private _resBoost = 1 + 0.25 * count _workingFactories;
if (PCF_EnableResourceUpgrade) then {
    {
        _x params ["_factory", "_level"];
        if (_factory in _workingFactories) then { _resBoost = _resBoost + 0.25 * _level };
    } forEach (missionNamespace getVariable ["A3UE_FactoryLevels", []]);
};

// PCF Resource upgrade income check start
if (PCF_EnableResourceUpgrade) then {
    private _currentRebelResourceUpgrades = missionNamespace getVariable ["A3UE_TotalRebelResourceUpgrades", 0];

    {
        if (sidesX getVariable [_x,sideUnknown] == teamPlayer and {!(_x in destroyedSites)}) then
        {
            _resAdd = _resAdd + 300;
        };
    } forEach resourcesX;
    _resAdd = (_resAdd + (300 * _currentRebelResourceUpgrades)) * _resBoost;

} else { // Antistasi default
    {
        if (sidesX getVariable [_x,sideUnknown] == teamPlayer and {!(_x in destroyedSites)}) then
        {
            _resAdd = _resAdd + (300 * _resBoost);
        };
    } forEach resourcesX;
};
// PCF Resource upgrade income check end

private _hrCount = server getVariable ["hr", 0];
private _hrReserveSalaries = 0;

if (tierWar > 1) then {
    _hrReserveSalaries = floor ((TEH_hrSalaries * skillFIA * _hrCount)/100);
};

_resAdd = [_resAdd] call SCRT_fnc_common_rebelSalary;
if (isNil "_resAdd" || {!finite _resAdd}) then {
    _resAdd = 25000;
};

_hrAdd = round _hrAdd;
_resAdd = round _resAdd;
if (!finite _resAdd) then { _resAdd = 25000; }; //either number is too large or something is broken
if (!finite _hrAdd) then { _hrAdd = 30; };
server setVariable ["hr", _hrAdd + _hrCount, true];
isNil {
    server setVariable ["resourcesFIA", _resAdd - _hrReserveSalaries + (server getVariable ["resourcesFIA", 0]), true];
};

isNil {
    (call A3A_fnc_rebelTrainingQuote) params ["_price"];
    if (_price == 0) exitWith {};
    private _outpostStaff = 0;
    {
        if (sidesX getVariable [_x, sideUnknown] == teamPlayer) then {
            _outpostStaff = _outpostStaff + count (garrison getVariable [_x, []]);
        };
    } forEach outposts;
    private _credits = _outpostStaff * round (missionNamespace getVariable ["TEH_trainingCreditsPerUnit", 100]);
    if (_credits > 0) then {
        TEH_trainingCredits = TEH_trainingCredits + _credits;
        publicVariable "TEH_trainingCredits";
    };
};
while { [] call A3A_fnc_rebelTrainingUpgrade } do {};

call A3A_fnc_checkWinCondition;

if (lossCondition isNotEqualTo 1) then {
    call A3A_fnc_checkLossCondition;
};

private _rebAirportsQuantity = {sidesX getVariable [_x,sideUnknown] == teamPlayer} count airportsX;
bombRuns = bombRuns + 0.25 * _rebAirportsQuantity;
publicVariable "bombRuns";

if (bombRuns > (_rebAirportsQuantity * 2)) then {
    bombRuns = _rebAirportsQuantity * 2;
};

if(tierWar > 2) then {
    supportPoints = supportPoints + 1;
};

if(supportPoints > maxSupportPoints) then {
    supportPoints = maxSupportPoints;
};

publicVariable "supportPoints";

// // Regular income of finite starting weapons
// private _equipMul = A3A_balancePlayerScale / 30;     // difficulty scaled. Hmm.
// {
//  if (_x isEqualType "") then { continue };
//  _x params ["_class", "_initCount"];
//  private _count = _initCount * _equipMul;
//  _count = if (_count % 1 > random 1) then { ceil _count } else { floor _count };
//  private _arsenalTab = _class call jn_fnc_arsenal_itemType;
//  [_arsenalTab, _class, _count] call jn_fnc_arsenal_addItem;
// } forEach (A3A_faction_reb get "initialRebelEquipment");

private _textX = format [localize "STR_comms_mp_taxes_income", _hrAdd, _resAdd, A3A_faction_civ get "currencySymbol",_hrReserveSalaries, A3A_faction_civ get "currencySymbol"];
private _textArsenal = [] call A3A_fnc_arsenalManage;
if (_textArsenal != "") then {_textX = format [localize "STR_comms_mp_arsenal_updated", _textX, _textArsenal]};
[petros, "taxRep", _textX] remoteExec ["A3A_fnc_commsMP", [teamPlayer, civilian]];
