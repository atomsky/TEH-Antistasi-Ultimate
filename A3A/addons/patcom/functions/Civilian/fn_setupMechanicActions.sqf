#include "dialogUtils.sqf"
params ["_mechanic"];

if (!hasInterface || {isNull _mechanic}) exitWith {};

private _currency = A3A_faction_civ get "currencySymbol";

_mechanic addAction [
    format [localize "STR_TEH_MECHANIC_ACTION_REPAIR",_currency],
    {
        params ["_target", "_caller", "_actionId", "_arguments"];
        _arguments params ["_sayToCaller"];

        private _price = 150;
        private _currency = A3A_faction_civ get "currencySymbol";

        private _nearbyCars = nearestObjects [_caller, ["Car"], 50] select {
            alive _x
            && {_x getVariable ["ownerSide", sideUnknown] == teamPlayer}
        };

        if (_nearbyCars isEqualTo []) exitWith {
            [_target, _caller, format [
                localize "STR_TEH_MECHANIC_NO_CAR",
                _price,
                _currency
            ]] call _sayToCaller;

            false
        };

        private _money = _caller getVariable ["moneyX", 0];
        if (_money < _price) exitWith {
            [_target, _caller, format [
                localize "STR_TEH_MECHANIC_INSUFFICIENT_FUNDS",
                _price,
                _currency
            ]] call _sayToCaller;

            false
        };

        private _vehicle = _nearbyCars # 0;

        [-_price, _caller, true] call A3A_fnc_addMoneyPlayer;

        private _expenseText = format [
            localize "STR_comms_mp_givemoney",
            name _caller,
            _price,
            _currency
        ];
        [petros, "income", _expenseText] remoteExec ["A3A_fnc_commsMP", _caller];

        // Full repair. setDamage should cover normal cases, hitpoints loop is here for modded/odd vehicles.
        _vehicle setDamage 0;

        private _hitPoints = (getAllHitPointsDamage _vehicle) param [0, []];
        {
            _vehicle setHitPointDamage [_x, 0];
        } forEach _hitPoints;

        [_target, _caller, format [
            localize "STR_TEH_MECHANIC_REPAIR_COMPLETE",
            _price,
            _currency
        ]] call _sayToCaller;

        true
    },
    _actionArgs,
    1.5,
    true,
    true,
    "",
    "alive _this && alive _target",
    3,
    false,
    "",
    ""
];
