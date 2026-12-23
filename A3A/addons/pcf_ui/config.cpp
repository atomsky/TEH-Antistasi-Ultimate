#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        addonRootClass = "A3A_core";
        requiredAddons[] = {"A3A_core", "A3A_pcf_save", "A3A_ultimate_dynamic_hover_menu"};
        A3A_compatibility[] = {12, 4};
        units[] = {};
        weapons[] = {};
        VERSION_CONFIG;
    };
};

class CfgFunctions {
    class A3UE_PCF {
        class UI {
            file = QPATHTOFOLDER(functions);
            class canManageAssets {};
            class openUpgradeMenu {};
            class refreshUpgradeMenu {};
            class onUpgradeSiteResponse {};
        };
    };
};

class A3U {
    class CfgMapContextMenu {
        class Location {
            class ContextBase;
            // PCF uses mode 3 for strongholds and watchposts; mode 4 disables travel.
            class A3A_ultimate_dynamic_hover_menu_FastTravel : ContextBase {
                title = "$STR_antistasi_dialogs_main_fast_travel";
                tooltipDisabled = "$STR_A3U_CONTEXT_FASTTRAVEL_PLAYER_ONLY";
                showIfDisabled = 1;
                condition = "(limitedFT != 4) && {sidesX getVariable [_marker, sideUnknown] isEqualTo teamPlayer} && {!([_marker] call A3A_fnc_isSiteDestroyed)}";
                statement = "_this spawn A3A_fnc_TEHTravelRadio";
                closeMap = 1;
            };
            class A3UE_PCF_ManageAssets : ContextBase {
                title = "$STR_a3ue_pcf_mrkMenu_assetUpgradeTitle";
                tooltip = "$STR_a3ue_pcf_mrkMenu_upgradeAssetsTooltip";
                condition = "_this call A3UE_PCF_fnc_canManageAssets";
                statement = "_this call A3UE_PCF_fnc_openUpgradeMenu";
                closeContextMenu = 0;
                priority = 30;
            };
        };
    };
};
