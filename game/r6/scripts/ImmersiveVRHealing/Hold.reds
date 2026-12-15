// Immersive VR Healing: hold the REAL healing item in the hand (option C, 2026-12-06).
//
// Why: an item spawned with CET's exEntitySpawner draws in the scene's render plane while the first-person arms draw
// in RPl_Weapon, so the hand showed through the item (user, 2026-12-06). The VR port holds its grenades and
// speedloaders as real items in a hand slot with the TransactionSystem's AddItemToSlot and ERenderingPlane.RPl_Weapon,
// and its notes say the plane is decided by that call, not by the item's template (port mods\redscript\
// CyberpunkVRPort_Hold\vrport_hold.reds:50-60). AddItemToSlot from CET returns true and attaches nothing (same file,
// :5-8), so it is called from here. The port's own CyberpunkVRPort_* scripts are renamed to .legacy by 0.2.7 at
// startup (knowledge vr-port.md), so this mod carries its own.
//
// What this does: the equipped healing item itself (EquipmentSystem's active consumable, already in the inventory)
// goes into a hand slot (AttachmentSlots.WeaponLeft), and comes back out with RemoveItemFromSlot(false), which leaves
// it in the inventory. No item is given, spent or destroyed. Placing it in the palm is done from Lua
// (modules\item.lua).
//
// What the game's scripts do about it (traced in game-2.5.reds, 2026-12-06): ScriptedPuppet.OnItemAddedToSlot applies
// the item record's OnAttach packages and refreshes the dual-wield weights (weapons only); PlayerPuppet.OnItemAddedToSlot
// only acts on weapons. The equipment system is not involved. Things that look at the slot later: anim features and
// effects forwarded to "held items", HasItemEquipped(leftHandItem) conditions, an unequip-end step that sends
// UnequipAll if any item is in a hand slot (:565388), the combat-gadget charge that moves a WeaponLeft item to
// WeaponRight (:572666). The test after this build checks those in game.

module ImmersiveVRHealing

// Put the equipped healing item into `slot` (a TweakDB name, e.g. "AttachmentSlots.WeaponLeft"), drawn with the
// first-person arms. Returns what the game returned; the item appears in the slot a frame later.
@addMethod(PlayerPuppet)
public func IVHHoldItem(slot: String) -> Bool {
  let data: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(this);
  if !IsDefined(data) { return false; }
  let item: ItemID = data.GetActiveConsumable();
  if !ItemID.IsValid(item) { return false; }
  let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(this.GetGame());
  if !ts.HasItem(this, item) { return false; }
  // highPriority: win the slot rather than queue; plane: drawn with the arms; keepWorldTransform false;
  // ignoreRestrictions true, as the port's full form does for items the short form doesn't place.
  return ts.AddItemToSlot(this, TDBID.Create(slot), item, true, null, ERenderingPlane.RPl_Weapon, false, true);
}

// Take whatever is in `slot` back out; false = keep it in the inventory (not destroyed).
@addMethod(PlayerPuppet)
public func IVHDropItem(slot: String) -> Bool {
  return GameInstance.GetTransactionSystem(this.GetGame()).RemoveItemFromSlot(this, TDBID.Create(slot), false);
}

// The record name of what is in `slot`, or "" when it is empty (for the log, and to tell "attached" from "accepted").
@addMethod(PlayerPuppet)
public func IVHItemInSlot(slot: String) -> String {
  let obj: ref<ItemObject> = GameInstance.GetTransactionSystem(this.GetGame()).GetItemInSlot(this, TDBID.Create(slot));
  if !IsDefined(obj) { return ""; }
  return TDBID.ToStringDEBUG(ItemID.GetTDBID(obj.GetItemID()));
}
