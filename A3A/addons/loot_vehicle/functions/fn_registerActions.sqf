/* Register the module's client-local actions for the TEH flat interaction list. */
if (!hasInterface) exitWith {};

private _register = {
    params ["_classes", "_descriptor"];
    {[_x, _descriptor] call teh_actions_fnc_addInteraction} forEach _classes;
};
private _vehicleClasses = ["LandVehicle", "Air", "Ship"];

// Pin Gather above other actions in the flat TEH Actions list.
private _gather = [
    "LootVehicleGatherAllLoot", localize "STR_TEH_LOOT_VEHICLE_GATHER_ALL", "a3\ui_f\data\IGUI\Cfg\Actions\loadVehicle_ca.paa",
    {true},
    {
        params ["_target", "_player"];
        private _dist = 5000;
        private _leads = [];
        {
            if ((side _x == Occupants || side _x == Invaders) && {side leader _x == side _x}) then {
                _leads pushBack leader _x;
            };
        } forEach allGroups;
        if !(_leads isEqualTo []) then {
            private _nearestLead = [_leads, _target] call BIS_fnc_nearestPosition;
            private _calc = floor (_target distance2D _nearestLead) - 50;
            _dist = _dist min (_calc max 5);
        };
        systemChat format [localize "STR_TEH_LOOT_VEHICLE_GATHER_STARTED", _dist];
        _player setCaptive false;
        private _holders = nearestObjects [_target, ["WeaponHolderSimulated"], _dist, false];
        private _containerList = nearestObjects [
            _target,
            ["CAManBase", "WeaponHolder", (A3A_faction_occ get "surrenderCrate"),
                (A3A_faction_inv get "surrenderCrate"), (A3A_faction_riv get "surrenderCrate"),
                "VirtualReammoBox_small_F"],
            _dist, false
        ] select {!alive _x || {!(_x isKindOf "CAManBase")}};
        private _loots = _holders + _containerList;
        if !(_loots isEqualTo []) then {
            [_target, _loots, _player, false] spawn loot_vehicle_fnc_transferToVehicle;
        } else {
            systemChat localize "STR_TEH_LOOT_VEHICLE_NOTHING_TO_GATHER";
        };
    }, [], 2, objNull, 1
];
[_vehicleClasses + ["ReammoBox_F"], _gather] call _register;

// Pack a dead unit and nearby dropped items into a fresh box.
[["CAManBase"], [
    "LootVehiclePackToBox", localize "STR_TEH_LOOT_VEHICLE_PACK_TO_BOX", "a3\ui_f\data\IGUI\Cfg\Actions\unloadVehicle_ca.paa",
    {params ["_target"]; !alive _target},
    {
        params ["_target", "_player"];
        private _pos = getPosATL _target;
        private _box = createVehicle ["VirtualReammoBox_small_F", [_pos # 0, _pos # 1, (_pos # 2) + 1], [], 0, "CAN_COLLIDE"];
        systemChat localize "STR_TEH_LOOT_VEHICLE_SCAVENGING";
        private _holders = nearestObjects [_target, ["WeaponHolderSimulated"], 5];
        private _containerList = nearestObjects [_target, ["CAManBase", "WeaponHolder"], 3] select {
            !alive _x || {!(_x isKindOf "CAManBase")}
        };
        [_box, _holders + _containerList, _player, true] spawn loot_vehicle_fnc_transferToVehicle;
        _player setCaptive false;
    }, [], 2
]] call _register;

// The root only checks the patient's eligibility. Offer treatment or a bandaging hint when the dialog opens.
private _canHealAlly = { !isNil "TEH_fnc_canHealAlly" && {_this call TEH_fnc_canHealAlly} };
[["CAManBase"], [
    "TEH_AllyTreatment", localize "STR_TEH_POW_ACTION_HEAL", "",
    _canHealAlly, {}, _canHealAlly, 3,
    {
        params ["_target", "", "_canHeal"];
        if (A3A_hasACEMedical && {[_target] call TEH_fnc_needsBandaging}) exitWith {
            [[
                "TEH_BandageFirst", localize "STR_TEH_POW_HEAL_BANDAGE_FIRST", "",
                _canHeal, { hint localize "STR_TEH_POW_HEAL_BANDAGE_FIRST" }, [], 3
            ]]
        };
        [[
            "TEH_Heal", localize "STR_TEH_POW_ACTION_HEAL", "",
            _canHeal,
            {
                params ["_target", "_caller"];
                if (!A3A_hasACEMedical) exitWith {
                    if !(_caller getVariable ["helping", false]) then { [_target, _caller] spawn A3A_fnc_actionRevive };
                };
                if ([_target] call TEH_fnc_needsBandaging) exitWith {
                    hint localize "STR_TEH_POW_HEAL_BANDAGE_FIRST";
                };
                [
                    30, [_target, _caller],
                    {
                        params ["_args"];
                        _args params ["_target", "_caller"];
                        if (_caller isEqualTo player && {_caller distance _target <= 3}) then {
                            [_target, "finishTEHHeal"] remoteExecCall ["A3A_fnc_flagaction", _target];
                        };
                    },
                    {
                        params ["_args", "", "", "_code"];
                        if (_code == 3 && {alive (_args#0)} && {[_args#0] call TEH_fnc_needsBandaging}) then {
                            hint localize "STR_TEH_POW_HEAL_BANDAGE_FIRST";
                        };
                    },
                    localize "STR_TEH_POW_HEAL_STABILIZING", _caller,
                    {
                        params ["_args"];
                        _args params ["_target", "_caller"];
                        [_target] call TEH_fnc_canHealAlly && {_caller distance _target <= 3}
                            && {!([_target] call TEH_fnc_needsBandaging)}
                    }
                ] call teh_actions_fnc_progressBar;
            }, [], 3
        ]]
    }
]] call _register;

// Saved profile loadouts are exposed as individual rows in the flat list.
[["SoldierGB"], [
    "TEH_SelectAILoadout", localize "STR_TEH_LOOT_VEHICLE_SELECT_AI_LOADOUT", "\A3\Ui_f\data\GUI\Rsc\RscDisplayArsenal\uniform_ca.paa",
    {
        params ["_target"];
        alive _target && {!isPlayer _target} && {!isNull boxX} && {_target distance boxX < 50}
    }, {}, [], 2,
    {
        params ["_target", "_player"];
        private _choices = [];
        private _data = profileNamespace getVariable ["bis_fnc_saveInventory_data", []];
        for "_i" from 0 to ((count _data) - 2) step 2 do {
            private _name = _data # _i;
            private _blob = _data # (_i + 1);
            if !(_name isEqualType "" && {_blob isEqualType []} && {((toLower _name) find "ai ") == 0}) then {
                continue;
            };
            private _label = _name select [3];
            if (_label isEqualTo "") then {_label = _name};
            _choices pushBack [
                format ["TEH_SelectAILoadout_%1", _i],
                format [localize "STR_TEH_LOOT_VEHICLE_SELECT_AI_LOADOUT_NAMED", _label],
                "\A3\Ui_f\data\GUI\Rsc\RscDisplayArsenal\uniform_ca.paa",
                {
                    params ["_target"];
                    alive _target && {!isPlayer _target} && {!isNull boxX} && {_target distance boxX < 50}
                },
                {
                    params ["_target", "_player", "_params"];
                    _params params ["_templateName", "_loadoutBlob"];
                    if (isNull _target || {!alive _target} || {side _target != teamPlayer}) exitWith {
                        [localize "STR_TEH_ARSENAL_LOADOUT_TITLE", localize "STR_TEH_LOOT_VEHICLE_LOADOUT_INVALID_TARGET"] call A3A_fnc_customHint;
                    };
                    if (isPlayer _target) exitWith {
                        ["Loadout", localize "STR_TEH_LOOT_VEHICLE_LOADOUT_PLAYER_TARGET"] call A3A_fnc_customHint;
                    };
                    if (isNull boxX || {_target distance boxX >= 50}) exitWith {
                        ["Loadout", localize "STR_TEH_LOOT_VEHICLE_LOADOUT_TOO_FAR"] call A3A_fnc_customHint;
                    };
                    // JNA accepts template, target unit, caller, and resolved blob.
                    [_templateName, _target, _player, _loadoutBlob] call JN_fnc_arsenal_loadInventory;
                },
                [_name, _blob], 2
            ];
        };
        if (_choices isEqualTo []) then {
            _choices pushBack [
                "TEH_SelectAILoadout_None", localize "STR_TEH_LOOT_VEHICLE_NO_AI_LOADOUTS",
                "\A3\Ui_f\data\GUI\Rsc\RscDisplayArsenal\uniform_ca.paa",
                {true},
                {["Loadout", localize "STR_TEH_LOOT_VEHICLE_SAVE_AI_LOADOUT"] call A3A_fnc_customHint},
                [], 2
            ];
        };
        _choices
    }
]] call _register;

if (missionNamespace getVariable ["TEH_VehicleFlags", false]) then {
    [_vehicleClasses, [
        "TEH_attachFlag", localize "STR_TEH_LOOT_VEHICLE_CHANGE_FLAG", "\A3\ui_f\data\igui\cfg\actions\takeflag_ca.paa",
        {params ["_target"]; alive _target},
        {
            params ["_target"];
            private _logic = "Logic" createVehicleLocal [0, 0, 0];
            _logic attachTo [_target, [0, 0, 0]];
            [_logic] call zen_modules_fnc_moduleAttachFlag;
        }, [], 2
    ]] call _register;
};

// The source vehicle stays fixed; the selected recipient is snapshotted in arguments.
[_vehicleClasses, [
    "TEH_QuickResupply", localize "STR_TEH_ACTION_QUICK_RESUPPLY", "\A3\Ui_f\data\IGUI\Cfg\Actions\reload_ca.paa",
    {
        params ["_target"];
        alive _target && {_target getVariable ["originalSide", sideUnknown] == teamPlayer}
            && {[_target] call loot_vehicle_fnc_isResupplySource}
    }, {}, [], 2,
    {
        params ["_target", "_player"];
        private _vehicles = nearestObjects [_target, ["LandVehicle", "Air", "Ship"], LootVehicleDistance] select {alive _x};
        _vehicles = _vehicles - [_target];
        _vehicles pushBack _target;
        private _recipients = [_player] + _vehicles;
        _recipients apply {
            private _recipient = _x;
            private _label = if (_recipient isEqualTo _player) then {
                localize "STR_TEH_QUICK_RESUPPLY_SELF"
            } else {
                format [localize "STR_TEH_QUICK_RESUPPLY_RECIPIENT", getText (configOf _recipient >> "displayName"), (_player distance _recipient) toFixed 1]
            };
            [
                format ["TEH_QuickResupply_%1", _forEachIndex], _label,
                "\A3\Ui_f\data\IGUI\Cfg\Actions\reload_ca.paa",
                {
                    params ["_source", "_caller", "_recipient"];
                    !isNull _recipient && {alive _recipient}
                        && {_recipient isEqualTo _caller || {_recipient distance _source <= LootVehicleDistance}}
                        && {alive _source}
                        && {_source getVariable ["originalSide", sideUnknown] == teamPlayer}
                        && {[_source] call loot_vehicle_fnc_isResupplySource}
                },
                {
                    params ["_source", "_caller", "_recipient"];
                    // JNA quickReload waits for cargo clearing, so invoke it scheduled.
                    [_recipient] spawn JN_fnc_arsenal_quickReload;
                },
                _recipient, 2
            ]
        }
    }
]] call _register;

//Vehicle Quick Resupply at the HQ
[_vehicleClasses, [
    "TEH_QuickResupplyV", localize "STR_TEH_QUICK_VEHICLE_RESUPPLY", "\A3\Ui_f\data\IGUI\Cfg\Actions\reload_ca.paa",
    {params ["_target"]; alive _target && {!isNull boxX} && {_target distance boxX < 50}},
    {params ["_target", "_player"]; [_target] spawn JN_fnc_arsenal_quickReload;},
    [], 2
]] call _register;

// StaticWeapon inherits LandVehicle, so these classes cover statics as well.
[_vehicleClasses, [
    "LootVehicleUnloadCasualties", localize "STR_TEH_LOOT_VEHICLE_UNLOAD_CASUALTIES", "a3\ui_f\data\IGUI\Cfg\Actions\unloadVehicle_ca.paa",
    {params ["_target"]; [_target] call loot_vehicle_fnc_canUnloadCasualties},
    {params ["_target"]; [_target] call loot_vehicle_fnc_unloadCasualties},
    [], 2
]] call _register;

[_vehicleClasses, [
    "LootVehicleSellAction", localize "STR_TEH_LOOT_VEHICLE_SELL_VEHICLE", "",
    {params ["_target"]; count crew _target == 0},
    {
        params ["_target", "_player"];
        if ([getPosATL _player] call A3A_fnc_enemyNearCheck) exitWith {
            ["Sell Vehicle", localize "STR_TEH_LOOT_VEHICLE_SELL_ENEMIES_NEARBY"] call SCRT_fnc_misc_deniedHint;
        };
        if (locked _target > 1) exitWith {
            [localize "Sell Vehicle", localize "Can't sell, the vehicle is locked."] call SCRT_fnc_misc_deniedHint;
        };
        [_player, _target] spawn A3A_fnc_sellVehicle;
    }, [], 2
]] call _register;

// Both the former direct nearest-holder action and explicit vehicle choices are rows.
[_vehicleClasses + ["B_CargoNet_01_ammo_F"], [
    "LootVehicleTransferAction", localize "STR_TEH_LOOT_VEHICLE_UNLOAD_CARGO", "a3\ui_f\data\IGUI\Cfg\Actions\unloadVehicle_ca.paa",
    {
        params ["_target"];
        !(([_target, _target] call loot_vehicle_fnc_getCargoHolders) isEqualTo [])
    }, {}, [], 2,
    {
        params ["_target", "_player"];
        private _choices = [[
            "LootVehicleTransferNearest", localize "STR_TEH_LOOT_VEHICLE_UNLOAD_NEAREST",
            "a3\ui_f\data\IGUI\Cfg\Actions\unloadVehicle_ca.paa",
            {!(([_this # 0, _this # 0] call loot_vehicle_fnc_getCargoHolders) isEqualTo [])},
            {
                params ["_target", "_player"];
                ([_player, _target] call loot_vehicle_fnc_getCargoHolders) params [["_nearest", objNull]];
                if (isNull _nearest) exitWith {
                    systemChat localize "STR_TEH_LOOT_VEHICLE_NO_NEARBY_VEHICLE";
                };
                systemChat localize "STR_TEH_LOOT_VEHICLE_USING_NEAREST";
                [_nearest, [_target], _player, false] spawn loot_vehicle_fnc_transferToVehicle;
            }, [], 2
        ]];
        {
            private _recipient = _x;
            _choices pushBack [
                format ["LootVehicleTransfer_%1", _forEachIndex],
                format [localize "STR_TEH_LOOT_VEHICLE_UNLOAD_RECIPIENT", getText (configOf _recipient >> "displayName"), (_player distance _recipient) toFixed 1],
                "a3\ui_f\data\IGUI\Cfg\Actions\unloadVehicle_ca.paa",
                {
                    params ["_source", "_caller", "_recipient"];
                    !isNull _recipient && {_recipient in ([_source] call loot_vehicle_fnc_getTransferDestinations)}
                },
                {
                    params ["_source", "_caller", "_recipient"];
                    [_recipient, [_source], _caller, false] spawn loot_vehicle_fnc_transferToVehicle;
                },
                _recipient, 2
            ];
        } forEach ([_target] call loot_vehicle_fnc_getTransferDestinations);
        _choices
    }
]] call _register;

