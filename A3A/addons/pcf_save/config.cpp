#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        addonRootClass = "A3A_core";
        requiredAddons[] = {"A3A_core"};
        A3A_compatibility[] = {12, 4};
        units[] = {};
        weapons[] = {};
        VERSION_CONFIG;
    };
};

class CfgFunctions {
    class A3UE_PCF {
        class Save {
            file = QPATHTOFOLDER(functions);
            class initSaveEvents { postInit = 1; };
            class getUpgradeCost {};
            class onServerGameLoad {};
            class onServerGameSave {};
            class recalculateUpgradeTotals {};
        };
    };
};
