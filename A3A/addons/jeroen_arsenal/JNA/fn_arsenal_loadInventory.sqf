#include "tehBulletPile.inc"
#include "..\defineCommon.inc"

//items that need to be removed from arsenal
_wasEquipped = [[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[]];
_toEquip = [[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[]];
_arrayMissing = [];
_arrayReplaced = [];

_addToArray = {
	private ["_array","_index","_item","_amount"];
	_array = _this select 0;
	_index = _this select 1;
	_item = _this select 2;
	_amount = _this select 3;

	if!(_index == -1 || _item isEqualTo ""||_amount == 0)then{
		_array set [_index,[_array select _index,[_item,_amount]] call jn_fnc_arsenal_addToArray];
	};
};

_removeFromArray = {
	private ["_array","_index","_item","_amount"];
	_array = _this select 0;
	_index = _this select 1;
	_item = _this select 2;
	_amount = _this select 3;

	if!(_index == -1 || _item isEqualTo ""|| _amount == 0)then{
		_array set [_index,[_array select _index,[_item,_amount]] call jn_fnc_arsenal_removeFromArray];
	};
};

_addArrays = {
	_array1 = +(_this select 0);
	_array2 = +(_this select 1);
	{
		_index = _foreachindex;
		{
			_item = _x select 0;
			_amount = _x select 1;
			[_array1,_index,_item,_amount]call _addToArray;
		} forEach _x;
	} forEach _array2;
	_array1;
};

_subtractArrays = {
	_array1 = +(_this select 0);
	_array2 = +(_this select 1);
	{
		_index = _foreachindex;
		{
			_item = _x select 0;
			_amount = _x select 1;
			[_array1,_index,_item,_amount]call _removeFromArray;
		} forEach _x;
	} forEach _array2;
	_array1;
};

_isItemBino = {
	getNumber(configFile >> "CfgWeapons" >> _this >> "type") == 4096;
};

// name that needed to be loaded
private _saveName = _this;
private _unit = player;
private _caller = player;
private _inventory = [];

// New supported forms:
// ["TemplateName"] call JN_fnc_arsenal_loadInventory;
// ["TemplateName", _unit] call JN_fnc_arsenal_loadInventory;
// ["TemplateName", _unit, _caller] call JN_fnc_arsenal_loadInventory;
// ["TemplateName", _unit, _caller, _inventoryBlob] call JN_fnc_arsenal_loadInventory;
if (_this isEqualType []) then {
    _saveName = _this param [0, "", [""]];
    _unit = _this param [1, player, [objNull]];
    _caller = _this param [2, player, [objNull]];
    _inventory = _this param [3, [], [[]]];
};

// If inventory blob was not passed in, resolve it locally by template name.
// This preserves old behavior.
if (_inventory isEqualTo []) then {
    private _saveData = profileNamespace getVariable ["bis_fnc_saveInventory_data", []];

    {
        if (_x isEqualType "" && {_x == _saveName}) exitWith {
            _inventory = _saveData select (_forEachIndex + 1);
        };
    } forEach _saveData;
};

//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////// REMOVE
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////// magazines (loaded)
{

	//["30Rnd_65x39_caseless_green",30,false,-1,"Uniform"]

	_loaded = _x select 2;
	if(_loaded)then{
		_mag = _x select 0;
		_ammoCount = _x select 1;
		_ammo = getText(configFile >> "CfgMagazines" >> _mag >> "ammo");
		
		//adding one mag
		[_wasEquipped,IDC_RSCDISPLAYARSENAL_TAB_CARGOMAGALL,_mag,1] call _addToArray;
		
		//adding all bullets
		[_wasEquipped,IDC_RSCDISPLAYARSENAL_TAB_CARGOBULLET,_ammo,_ammoCount] call _addToArray;
		//no need to remove because uniform, vest and backpack get replaced.
	};
}forEach magazinesAmmoFull _unit;

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////// assinged items
_assignedItems_old = assignedItems _unit + [headgear _unit] + [goggles _unit];
{
	_item = _x;
	_amount = 1;
	_index = _item call jn_fnc_arsenal_itemType;

	if (_item call _isItemBino) then {
		_unit removeWeaponGlobal _item;
	} else {
		_unit unlinkItem _item;
	};

	[_wasEquipped,_index,_item,_amount]call _addToArray;
} forEach _assignedItems_old - [""];

//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////  weapon attachments
_attachments = primaryWeaponItems _unit + secondaryWeaponItems _unit + handgunItems _unit;
{
	_item = _x;
	_amount = 1;
	_index = _item call jn_fnc_arsenal_itemType;
	[_wasEquipped,_index,_item,_amount]call _addToArray;
} forEach _attachments;

//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////	weapons
_weapons = [primaryWeapon _unit, secondaryWeapon _unit, handgunWeapon _unit];
{
	_item = _x;
	_amount = 1;
	_index = _foreachindex;
	_unit removeWeaponGlobal _item;
	[_wasEquipped,_index,_item,_amount]call _addToArray;
} forEach _weapons;

//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////	uniform backpack vest (inc itmes)
_uniform_old = uniform _unit;
_vest_old = vest _unit;
_backpack_old = backpack _unit;

//remove items from containers
{
	_array = (_x call jn_fnc_arsenal_cargoToArray);
	//remove because they where already added
	_wasEquipped = [_wasEquipped, _array] call _addArrays;
} forEach [uniformContainer _unit, vestContainer _unit, backpackContainer _unit];

//remove containers
removeUniform _unit;
[_wasEquipped,IDC_RSCDISPLAYARSENAL_TAB_UNIFORM,_uniform_old,1]call _addToArray;
removeVest _unit;
[_wasEquipped,IDC_RSCDISPLAYARSENAL_TAB_VEST,_vest_old,1]call _addToArray;
removeBackpack _unit;
[_wasEquipped,IDC_RSCDISPLAYARSENAL_TAB_BACKPACK,_backpack_old,1]call _addToArray;


//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////  ADD
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
_isMember = _unit call A3A_fnc_isMember;
_availableItems = [jna_dataList, _wasEquipped] call _addArrays;
_itemCounts =+ _availableItems;
// reduce available items by guest limits for non-members
{
	_index = _foreachindex;
	_subArray = _x;
	_isMagArray = (_index == IDC_RSCDISPLAYARSENAL_TAB_CARGOMAG) || (_index == IDC_RSCDISPLAYARSENAL_TAB_CARGOMAGALL);
	_arrayMin = jna_minItemMember select _index;
	{
		_item = _x select 0;
		_amount = (_x select 1);
		if (_amount != -1 && !_isMember) then {
			_itemMin = A3A_arsenalLimits getOrDefault [_item, _arrayMin];
			//if (_isMagArray) then { _itemMin = _itemMin * getNumber (configFile >> "CfgMagazines" >> _item >> "count") };
			_subArray set [_foreachindex, [_item, (_amount - _itemMin) max 0]];
		};
	} forEach _subArray;
	_availableItems set [_index, _subArray];
} forEach _availableItems;

//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////  assinged items
_assignedItems = ((_inventory select 9) + [_inventory select 3] + [_inventory select 4] + [_inventory select 5]);					//todo add binocular batterys
{
	_item = _x;
	_amount = 1;
	_index = _item call jn_fnc_arsenal_itemType;

	if(_index == -1) then {
		_arrayMissing = [_arrayMissing,[_item,_amount]] call jn_fnc_arsenal_addToArray;
	} else {

		//TFAR fix
		private _radioName = getText(configFile >> "CfgWeapons" >> _item >> "tf_parent");
		if(_radioName isNotEqualTo "")then{
			_item =_radioName;
		};

		//ACRE fix
		private _radioName = getText(configFile >> "CfgVehicles" >> _item >> "acre_baseClass");
		if(_radioName isNotEqualTo "")then{
			_item =_radioName;
		};
		
        //Weapon Stack fix
        private _weaponname = getText(configFile >> "CfgWeapons" >> _item >> "baseWeapon");
        if(_weaponname isNotEqualTo "")then{
            _item = _weaponname
        };

        //RHS Sight Stack fix
        private _sightname = getText(configFile >> "CfgWeapons" >> _item >> "rhs_optic_base");
        if(_sightname isNotEqualTo "")then{
            _item = _sightname
        };

		_isBino = _item call _isItemBino;

		call {
			if ([_itemCounts select _index, _item] call jn_fnc_arsenal_itemCount == -1) exitWith {
				if (_isBino) then {
					_unit addWeapon _item;
				} else {
					_unit linkItem _item;
				};
			};
			if ([_availableItems select _index, _item] call jn_fnc_arsenal_itemCount > 0) then {
				if (_isBino) then {
					_unit addWeapon _item;
				} else {
					_unit linkItem _item;
				};
				[_toEquip,_index,_item,_amount]call _addToArray;
				[_availableItems,_index,_item,_amount]call _removeFromArray;
			} else {
				_arrayMissing = [_arrayMissing,[_item,_amount]] call jn_fnc_arsenal_addToArray;
			};
		};

	};
} forEach _assignedItems - [""];

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////// weapons and attachments
removeBackpack _unit;
_unit addBackpack "B_Carryall_oli"; //add ammo to gun, can only be done by first adding a mag.
_weapons = [_inventory select 6,_inventory select 7,_inventory select 8];
{
	private ["_item"];
	_item = _x select 0;

	if!(_item isEqualTo "")then{
		private ["_itemAttachmets","_itemMag","_amount","_ammoToLoad","_index","_indexMag"];
		_itemAttachmets = _x select 1;
		_itemMag = _x select 2;
		_amount = 1;
		//returns [index, ammo, available, amount]
		_ammoToLoad = [_itemMag] call JN_fnc_arsenal_magLoadBullets;
		_index = _foreachindex;
		_indexMag = IDC_RSCDISPLAYARSENAL_TAB_CARGOMAGALL;

		//add ammo to backpack, which need to be loaded in the gun.
		call {
			_amountMagAvailable = [_availableItems select _indexMag, _itemMag] call jn_fnc_arsenal_itemCount;
			
			if (_amountMagAvailable != 0) then {
				//take mag
				[_toEquip,_indexMag,_itemMag,1] call _addToArray;
				[_availableItems,_indexMag,_itemMag,1] call _removeFromArray;
				
				//take ammo
				[_toEquip,_ammoToLoad#0,_ammoToLoad#1,_ammoToLoad#2] call _addToArray;
				[_availableItems,_ammoToLoad#0,_ammoToLoad#1,_ammoToLoad#2] call _removeFromArray;
				
				//give _unit loaded mag
				_unit addMagazine [_itemMag, _ammoToLoad#2];
			} else {
				_arrayMissing = [_arrayMissing,[_itemMag,_amountMag]] call jn_fnc_arsenal_addToArray;
			};
		};

		//adding the gun
		call {
			if ((_index != -1) AND ([_itemCounts select _index, _item] call jn_fnc_arsenal_itemCount == -1)) exitWith {
				_unit addWeapon _item;
			};

			if ((_index != -1) AND {[_availableItems select _index, _item] call jn_fnc_arsenal_itemCount > 0}) then {
				_unit addWeapon _item;
				[_toEquip,_index,_item,_amount] call _addToArray;
				[_availableItems,_index,_item,_amount] call _removeFromArray;
			} else {
				_arrayMissing = [_arrayMissing,[_item,_amount]] call jn_fnc_arsenal_addToArray;
			};
		};

		//add attachments
		{
			_itemAcc = _x;
			if(_itemAcc isNotEqualTo "")then{
				_amountAcc = 1;

				_indexAcc = _itemAcc call jn_fnc_arsenal_itemType;

				call {
					if ((_indexAcc != -1) AND ([_itemCounts select _indexAcc, _itemAcc] call jn_fnc_arsenal_itemCount == -1)) exitWith {
						switch _index do{
							case IDC_RSCDISPLAYARSENAL_TAB_PRIMARYWEAPON:{_unit addPrimaryWeaponItem _itemAcc;};
							case IDC_RSCDISPLAYARSENAL_TAB_SECONDARYWEAPON:{_unit addSecondaryWeaponItem _itemAcc;};
							case IDC_RSCDISPLAYARSENAL_TAB_HANDGUN:{_unit addHandgunItem _itemAcc;};
						};
					};

					if ((_indexAcc != -1) AND {[_availableItems select _indexAcc, _itemAcc] call jn_fnc_arsenal_itemCount > 0}) then {
						switch _index do{
							case IDC_RSCDISPLAYARSENAL_TAB_PRIMARYWEAPON:{_unit addPrimaryWeaponItem _itemAcc;};
							case IDC_RSCDISPLAYARSENAL_TAB_SECONDARYWEAPON:{_unit addSecondaryWeaponItem _itemAcc;};
							case IDC_RSCDISPLAYARSENAL_TAB_HANDGUN:{_unit addHandgunItem _itemAcc;};
						};
						[_toEquip,_indexAcc,_itemAcc,_amountAcc] call _addToArray;
						[_availableItems,_indexAcc,_itemAcc,_amountAcc] call _removeFromArray;
					} else {
						_arrayMissing = [_arrayMissing,[_itemAcc,_amountAcc]] call jn_fnc_arsenal_addToArray;
					};
				};
			};
		}forEach _itemAttachmets;
	};
} forEach _weapons;
removeBackpack _unit;

//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////  vest, uniform and backpack
_uniform = _inventory select 0 select 0;
_vest = _inventory select 1 select 0;
_backpack = _inventory select 2 select 0;

_uniformItems = _inventory select 0 select 1;
_vestItems = _inventory select 1 select 1;
_backpackItems = _inventory select 2 select 1;

//add containers
_containers = [_uniform,_vest,_backpack];
private _removeContainerFuncs = [{removeUniform _unit;},{removeVest _unit;},{removeBackpackGlobal _unit;}];
private _addContainerFuncs = [
                              {_unit forceAddUniform (_this select 0);},
                              {_unit addVest (_this select 0);},
                              {_unit addBackpack (_this select 0);}
														 ];
{
	_item = _x;
	if(_item isNotEqualTo "")then{
		_amount = 1;
		_index = [
			IDC_RSCDISPLAYARSENAL_TAB_UNIFORM,
			IDC_RSCDISPLAYARSENAL_TAB_VEST,
			IDC_RSCDISPLAYARSENAL_TAB_BACKPACK
		] select _foreachindex;
		
		_addContainerFunc = (_addContainerFuncs select _foreachindex);
		
		call {
			if ([_itemCounts select _index, _item] call jn_fnc_arsenal_itemCount == -1) exitWith {
				[_item] call _addContainerFunc;
			};

			if ([_availableItems select _index, _item] call jn_fnc_arsenal_itemCount > 0) then {
				[_item] call _addContainerFunc;
				[_toEquip,_index,_item,_amount] call _addToArray;
				[_availableItems,_index,_item,_amount] call _removeFromArray;
			} else {
				_oldItem = [_uniform_old,_vest_old,_backpack_old] select _foreachindex;
				if (_oldItem isNotEqualTo "") then {
					[_oldItem] call _addContainerFunc;
					_arrayReplaced = [_arrayReplaced,[_item,_oldItem]] call jn_fnc_arsenal_addToArray;
					[_toEquip,_index,_oldItem,1] call _addToArray;
				} else {
					_arrayMissing = [_arrayMissing,[_item,_amount]] call jn_fnc_arsenal_addToArray;
				};
			};
		};
	};
} forEach _containers;

// because addItemCargo doesn't enable grenades
_addItemToContainer = {
	params ["_containerIndex", "_item"];
	switch (_containerIndex) do {
		case 0: { _unit addItemToUniform _item };
		case 1: { _unit addItemToVest _item };
		default { _unit addItemToBackpack _item };
	};
};

//add items to containers
{
	_container = call (_x select 0);
	_items = _x select 1;
	_containerIndex = _forEachIndex;

	{
		_item = _x;
		_index = _item call jn_fnc_arsenal_itemType;
		if(_index == -1)then{
			_amount = 1; // we will never know the ammo count in the magazines anymore :c
			_arrayMissing = [_arrayMissing,[_item,_amount]] call jn_fnc_arsenal_addToArray;
		} else {
			_amountAvailable = [_availableItems select _index, _item] call jn_fnc_arsenal_itemCount;

			if (_index == IDC_RSCDISPLAYARSENAL_TAB_CARGOMAGALL) then {
				_amount = 1;
				_available = [_itemCounts select _index, _item] call jn_fnc_arsenal_itemCount;
				_ammoToLoad = [_item,_availableItems] call JN_fnc_arsenal_magLoadBullets;
				if (_available!=0) then {
					//taking mag from the transaction array
					[_toEquip,_index,_item,_amount] call _addToArray;
					[_availableItems,_index,_item,_amount] call _removeFromArray;
					
					//commit magazine load
					[_toEquip,_ammoToLoad#0,_ammoToLoad#1,_ammoToLoad#2] call _addToArray;
					[_availableItems,_ammoToLoad#0,_ammoToLoad#1,_ammoToLoad#2] call _removeFromArray;
					_container addMagazineAmmoCargo  [_item,1, _ammoToLoad # 2];
				} else {
					_arrayMissing = [_arrayMissing,[_item,1]] call jn_fnc_arsenal_addToArray;
				};				
			} else {
				_amount = 1;
				if ([_itemCounts select _index, _item] call jn_fnc_arsenal_itemCount == -1) exitWith {
					[_containerIndex, _item] call _addItemToContainer;
				};

				if (_amountAvailable >= _amount) then {
					[_containerIndex, _item] call _addItemToContainer;
					[_toEquip,_index,_item,_amount] call _addToArray;
					[_availableItems,_index,_item,_amount] call _removeFromArray;
				} else {
					_arrayMissing = [_arrayMissing,[_item,_amount]] call jn_fnc_arsenal_addToArray;
				};
			};
		};
	} forEach _items;
} forEach [
	[{uniformContainer _unit},_uniformItems],
	[{vestContainer _unit},_vestItems],
	[{backpackContainer _unit},_backpackItems]
];


//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////  Update global
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

private _lookupConfigName = {
	private _class = param [0];
	private _configs = "configName _x == _class" configClasses (configFile >> "CfgWeapons");
	if (_configs isNotEqualTo []) exitWith {
		[_configs select 0] call BIS_fnc_displayName;
	};
	private _configs = "configName _x == _class" configClasses (configFile >> "CfgMagazines");
	if (_configs isNotEqualTo []) exitWith {
		[_configs select 0] call BIS_fnc_displayName;
	};
	_class;
};

_arrayAdd = [_wasEquipped, _toEquip] call _subtractArrays; //remove items that where not added
_arrayRemove = [_toEquip, _wasEquipped] call _subtractArrays;

_arrayAdd call jn_fnc_arsenal_addItem;
_arrayRemove call jn_fnc_arsenal_removeItem;

//create text for missing and replaced items
//we could use ingame names here but some items might not be ingame(disabled mod), but if you feel like it you can still add it.

_reportTotal = "";
_reportReplaced = "";
{
	_nameNew = [_x select 0] call _lookupConfigName;
	_nameOld = [_x select 1] call _lookupConfigName;
	_reportReplaced = _reportReplaced + _nameOld + " has been kept, because there is no " + _nameNew + "\n";
} forEach _arrayReplaced;

if(_reportReplaced isNotEqualTo "")then{
	_reportTotal = ("These items were not in the Arsenal, so the originals have been kept:\n" + _reportReplaced+"\n");
};

_reportMissing = "";
{
	_name = [_x select 0] call _lookupConfigName;
	_amount = _x select 1;
	_reportMissing = _reportMissing + _name + " (" + (str _amount) + "x)\n";
}forEach _arrayMissing;

if(_reportMissing isNotEqualTo "")then{
	_reportTotal = (_reportTotal+"These items were not in the Arsenal:\n" + _reportMissing+"\n");
};

if(_reportTotal isNotEqualTo "")then{
	titleText[_reportTotal, "PLAIN"];
};


/*
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
[
	"13",
	[
		["U_BG_Guerilla2_3",["30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green"]],
		["",[]],
		["B_Carryall_oli",["30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green","30Rnd_65x39_caseless_green"]],
		"H_Beret_blk",
		"G_Bandanna_blk",
		"Binocular",
		["arifle_TRG21_F",["","","",""],""],
		["launch_I_Titan_F",["","","",""],"Titan_AA"],
		["",["","","",""],""],
		["ItemMap","ItemCompass","ItemWatch","ItemRadio","ItemGPS","NVGoggles"],
		["GreekHead_A3_01","Male01GRE",""]
	]
]
*/