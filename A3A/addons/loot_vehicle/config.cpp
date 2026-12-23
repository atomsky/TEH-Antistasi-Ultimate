#include "script_component.hpp"

class CfgPatches
{
    class loot_vehicle
    {
        name = "Loot Vehicle";
        author = "[1Tac] Bear, dawidseksi, atomsky";
        authorUrl = "http://www.teamonetactical.com/";
        requiredVersion = REQUIRED_VERSION;
        requiredAddons[] = { "teh_actions", "cba_settings" };
        units[] = {};
        weapons[] = {};
    };
};

class CfgFunctions
{
    class loot_vehicle
    {
        class Loot_Transfer
        {
            file = QPATHTOFOLDER(functions);
            class transferToVehicle {};
            class extractLoot {};
            class isEmptySource {};
            class isIntelProtected {};
            class protectPersonalLoot {};
            class scavengeLocations {};
            class scavengeArea {};
            class scavengeSource {};
            class scavengeSourceClasses {};
            class looterAmbush {};
            class registerActions {};
            class getCargoHolders {};
            class getTransferDestinations {};
            class isResupplySource {};
            class canUnloadCasualties {};
            class unloadCasualties {};
            class unloadCasualtiesLocal {};
        };
    };
};

class Extended_PostInit_EventHandlers
{
    class loot_vehicle
    {
        init = "call compile preprocessFileLineNumbers '\x\A3A\addons\loot_vehicle\XEH_postInit.sqf'";
    };
};

class Extended_Put_EventHandlers
{
    class CAManBase
    {
        loot_vehicle_personalLoot = "_this call loot_vehicle_fnc_protectPersonalLoot";
    };
};
