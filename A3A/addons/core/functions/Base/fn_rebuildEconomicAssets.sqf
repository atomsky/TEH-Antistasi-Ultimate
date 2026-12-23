// Repairs the destroyed factory or resource site.
// Factories use the immediate commander purchase. Resource sites use the delivery mission.
#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()
if (!isServer) exitWith { Error("Server-only function miscalled") };

params [["_economicSite", "", [""]], ["_requester", objNull, [objNull]], ["_quotedCost", -1, [0]]];

if (_economicSite in factories) exitWith {
    if (isNil "serverInitDone" || {isNull _requester} || {!isPlayer _requester} || {_requester != theBoss}) exitWith {};
    if (isRemoteExecuted && {remoteExecutedOwner != owner _requester}) exitWith {};

    private _failure = "";
    isNil {
        if (sidesX getVariable [_economicSite, sideUnknown] != teamPlayer || {!(_economicSite in destroyedSites)}) exitWith {
            _failure = "STR_TEH_FACTORY_RESTORE_UNAVAILABLE";
        };
        private _cost = round (missionNamespace getVariable ["TEH_factoryRestoreCost", 5000]);
        if (_quotedCost != _cost || {resourcesIsChanging}) exitWith {
            _failure = "STR_TEH_PURCHASE_RETRY";
        };
        if (server getVariable ["resourcesFIA", 0] < _cost) exitWith {
            _failure = "STR_A3U_rebuild_insufficient_funds";
        };
        [0, -_cost] call A3A_fnc_resourcesFIA;
        destroyedSites = destroyedSites - [_economicSite];
        publicVariable "destroyedSites";
    };
    if (_failure != "") exitWith {
        [localize "STR_notifiers_rebuild_assets_header", localize _failure] remoteExecCall ["A3A_fnc_customHint", _requester];
    };

    [_economicSite] call A3A_fnc_mrkUpdate;
    private _name = [_economicSite] call A3A_fnc_localizar;
    ["TaskSucceeded", ["", format [localize "STR_notifiers_rebuild_assets_success", _name]]] remoteExec ["BIS_fnc_showNotification", [teamPlayer, civilian]];
    Info_2("Restored factory %1 for %2", _economicSite, _quotedCost);
};

if !(_economicSite in resourcesX) exitWith {};

Debug_1("Entered A3A_fnc_rebuildEconomicAssets for %1", _economicSite);

if !(_economicSite in destroyedSites) exitWith { Error("Attempted to rebuild invalid economic site") };

Info_1("Rebuilding %1", _economicSite);

// Remove from destroyed sites
destroyedSites = destroyedSites - [_economicSite];
publicVariable "destroyedSites";

// Repair factory or resource buildings at the site
private _repairTypes = ["Building", "House"]; // So depots and such in resources and factories can be rebuilt, could be too loose
private _economicSitePosition = getMarkerPos _economicSite;
private _economicBuildings = nearestObjects [_economicSitePosition, _repairTypes, 250];
{
    [_x] call A3A_fnc_repairRuinedBuilding;
} forEach _economicBuildings;

// Notify players about successful rebuild
private _nameX = [_economicSite] call A3A_fnc_localizar;
["TaskSucceeded", ["", format [localize "STR_notifiers_rebuild_assets_success", _nameX]]] remoteExec ["BIS_fnc_showNotification",[teamPlayer, civilian]];

Info_1("%1 has been Rebuilt.", _economicSite);
