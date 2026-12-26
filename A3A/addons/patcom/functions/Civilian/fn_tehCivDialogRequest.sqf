/*
    Author: TEH
    Description:
        Handles shared effects of a loyal civilian's town and soldier dialogs.

    Arguments:
        <Object> Civilian
        <Object> Player asking the question
        <String> Dialog topic ("city" or "soldiers")

    Return Value:
        <Bool> Whether the civilian gave intel or requested a mission

    Scope: Server
    Environment: Unscheduled
*/

params [["_unit", objNull, [objNull]], ["_caller", objNull, [objNull]], ["_topic", "", [""]]];

if (!isServer || {!allowCivDialog}) exitWith {false};
if (!alive _unit || {!alive _caller} || {!isPlayer _caller}) exitWith {false};
if (isRemoteExecuted && {remoteExecutedOwner != owner _caller}) exitWith {false};
if (!isNull objectParent _caller || {_caller distance _unit > 4}) exitWith {false};
if !((_unit getVariable ["TEH_Town", ""]) in citiesX) exitWith {false};
if !(_unit getVariable ["TEH_DialogStarted", false]) exitWith {false};
if !(_unit getVariable ["TEH_RebelLoyalty", false]) exitWith {false};

if (_topic isEqualTo "soldiers") exitWith {
    if (_unit getVariable ["TEH_noIntel", true] || {_unit getVariable ["TEH_CivSoldierIntelDone", false]}) exitWith {false};
    _unit setVariable ["TEH_CivSoldierIntelDone", true, true];

    private _intelMessage = if (hideEnemyMarkers && {!isNil "A3U_fnc_revealRandomZones"} && {random 100 < 35}) then {
        [1, "A civilian has revealed a zone"] call A3U_fnc_revealRandomZones;
        selectRandom ["STR_TEH_CIVILIAN_ZONE_INTEL_01", "STR_TEH_CIVILIAN_ZONE_INTEL_02", "STR_TEH_CIVILIAN_ZONE_INTEL_03"]
    } else {
        private _intel = ["Civilian", Occupants] call A3A_fnc_selectIntel;
        switch (_intel) do {
            case 502: {selectRandom ["STR_antistasi_actions_talk_with_civ_success_dealer1", "STR_antistasi_actions_talk_with_civ_success_dealer2"]};
            case 301: {selectRandom ["STR_antistasi_actions_talk_with_civ_success_traitor1", "STR_antistasi_actions_talk_with_civ_success_traitor2"]};
            case 302: {selectRandom ["STR_antistasi_actions_talk_with_civ_success_money1", "STR_antistasi_actions_talk_with_civ_success_money2"]};
            case 102: {selectRandom ["STR_antistasi_actions_talk_with_civ_success_decryption1", "STR_antistasi_actions_talk_with_civ_success_decryption2"]};
            default {"STR_antistasi_actions_talk_with_civ_fail1"};
        };
    };

    _unit setVariable ["TEH_CivSoldierIntelSucceeded", true, true];
    [_unit, _intelMessage] remoteExecCall ["A3A_fnc_tehCivDialogReply", _caller];
    true
};

if (_topic isNotEqualTo "city") exitWith {false};
if (_unit getVariable ["TEH_CivRescueRolled", false]) exitWith {false};
if (missionNamespace getVariable ["A3U_dialogCivMissionInProgress", false]) exitWith {false};

private _possibleMarkers = ([citiesX, _unit, true] call A3A_fnc_findIfNearAndHostile) - destroyedSites;
if (_possibleMarkers isEqualTo []) exitWith {false};

_unit setVariable ["TEH_CivRescueRolled", true, true];
if (random 100 >= 10) exitWith {false};

private _missions = [
    ["A3A_fnc_RES_Refugees", ["STR_antistasi_actions_talk_with_civ_success_ref1", "STR_antistasi_actions_talk_with_civ_success_ref2"]],
    ["A3A_fnc_RES_Informer", ["STR_antistasi_actions_talk_with_civ_success_info1", "STR_antistasi_actions_talk_with_civ_success_info2"]],
    ["A3A_fnc_RES_Prisoners", ["STR_antistasi_actions_talk_with_civ_success_prisoners1", "STR_antistasi_actions_talk_with_civ_success_prisoners2"]]
];
if (tierWar >= 5) then {
    _missions pushBack ["A3A_fnc_RES_Deserters", ["STR_antistasi_actions_talk_with_civ_success_Deserters1", "STR_antistasi_actions_talk_with_civ_success_Deserters2"]];
};

(selectRandom _missions) params ["_mission", "_responses"];
missionNamespace setVariable ["A3U_dialogCivMissionInProgress", true, true];
[[selectRandom _possibleMarkers], _mission] call A3A_fnc_scheduler;
[_unit, selectRandom _responses] remoteExecCall ["A3A_fnc_tehCivDialogReply", _caller];
true
