// Immersive VR Healing: the game side of healing (step 1, 2026-12-06).
//
// 1. OUR HEAL. Since 2026-12-06 a gesture heals with IVHHealDirect (route B, below): the item's own heal action,
//    with no animation. IVHRequestHeal (route A, the d-pad's request, the game's own steps and animation) is kept
//    for comparison but no longer used: its animation drove the VR arm.
//
// 2. THE WEAPON WHEEL'S SWITCH NO LONGER HEALS. The VR port's wheel, on choosing a DIFFERENT healing item, puts it
//    on the heal button (HotkeyAssignmentRequest) and, once the button shows it, sends the same heal request
//    (port 0.2.7 menu_wheel.rs:533-552, 1288-1296; it gives up after CONSUME_WAIT = 1.0 s, :44). So: when the heal
//    button changes to a different item, the FIRST heal request within 1 s is not passed on. Choosing the item that
//    is already on the button sends no assignment, so that still heals (the port's quick heal). The d-pad, our
//    gestures and looting a healing item never change the button, so they are never affected.
//    Known edge: a switch in the inventory screen followed by the d-pad within 1 s loses that one d-pad heal.
//
// 3. THE D-PAD HEAL CAN BE SWITCHED OFF (2026-12-06; Mod Settings > Immersive VR Healing > Feel > "D-pad heals").
//    Releasing d-pad up runs the heal check in five upper-body states (game-2.5.reds: ForceEmptyHandsEvents :594767,
//    ForceSafeEvents :595044, EmptyHandsEvents :595793, SingleWieldEvents :596330, DualWieldEvents :597246). All five
//    ask DefaultTransition.CheckActiveConsumable (:259322) first, and nothing else calls it. With the setting off it
//    answers "no healing item", so the press does nothing: no heal, no HUD flash, no empty sound, no "restricted"
//    notice (those come from checks after it). Our gestures heal with IVHHealDirect and never ask it; the VR port's
//    weapon-wheel quick heal sends its own request, so it still heals.
//
// redscript can't log to a file (knowledge troubleshooting.md), so the CET side reads the counters below and logs.

module ImmersiveVRHealing

// How long after a heal-button switch the wheel's heal request is expected (the port's CONSUME_WAIT).
public static func IVHSwitchWindow() -> Float { return 1.0; }

// Public: PlayerPuppet's methods below read and write them.
@addField(EquipmentSystemPlayerData)
public let m_ivhSwitchPending: Bool;

@addField(EquipmentSystemPlayerData)
public let m_ivhSwitchTime: Float;

@addField(EquipmentSystemPlayerData)
public let m_ivhWheelSkips: Int32;

@addField(EquipmentSystemPlayerData)
public let m_ivhOwnHeals: Int32;

@addField(EquipmentSystemPlayerData)
public let m_ivhLastSkipped: String;

@addField(EquipmentSystemPlayerData)
public let m_ivhDpadBlocked: Int32;

// The "D-pad heals" setting (Settings.reds); on when the settings service isn't there.
public static func IVHDpadHealsOn() -> Bool {
  let settings: ref<ImmersiveVRHealingSettings> = GameInstance.GetScriptableServiceContainer()
    .GetService(n"ImmersiveVRHealing.ImmersiveVRHealingSettings") as ImmersiveVRHealingSettings;
  return !IsDefined(settings) || settings.dpadHeals;
}

// Section 3 above: only the d-pad-up heal checks call this, and only on the frame d-pad up is released.
@wrapMethod(DefaultTransition)
protected const final func CheckActiveConsumable(const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
  if !IVHDpadHealsOn() {
    let data: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(scriptInterface.owner);
    if IsDefined(data) { data.m_ivhDpadBlocked += 1; }
    return false;
  }
  return wrappedMethod(scriptInterface);
}

@addMethod(EquipmentSystemPlayerData)
private func IVHNow() -> Float {
  if !IsDefined(this.m_owner) { return 0.0; }
  return EngineTime.ToFloat(GameInstance.GetSimTime(this.m_owner.GetGame()));
}

@wrapMethod(EquipmentSystemPlayerData)
public final func OnHotkeyAssignmentRequest(request: ref<HotkeyAssignmentRequest>) {
  let before: ItemID = this.GetItemIDFromHotkey(EHotkey.DPAD_UP);
  wrappedMethod(request);
  if Equals(request.GetHotkey(), EHotkey.DPAD_UP) && request.ItemID() != before {
    this.m_ivhSwitchPending = true;
    this.m_ivhSwitchTime = this.IVHNow();
  }
}

@wrapMethod(EquipmentSystemPlayerData)
public final func OnEquipmentSystemWeaponManipulationRequest(request: ref<EquipmentSystemWeaponManipulationRequest>) {
  if Equals(request.requestType, EquipmentManipulationAction.RequestConsumable) && this.m_ivhSwitchPending {
    this.m_ivhSwitchPending = false;
    if this.IVHNow() - this.m_ivhSwitchTime <= IVHSwitchWindow() {
      this.m_ivhWheelSkips += 1;
      this.m_ivhLastSkipped = TDBID.ToStringDEBUG(ItemID.GetTDBID(this.GetItemIDFromHotkey(EHotkey.DPAD_UP)));
      return;
    }
  }
  wrappedMethod(request);
}

// ------------------------------------------------------------------ called from the CET side (modules\heal.lua)

// Heal with the equipped healing item, the way the d-pad does. The caller has already checked the game would
// allow it. Clears a pending wheel switch first, so our own heal is never the one held back.
@addMethod(PlayerPuppet)
public func IVHRequestHeal() -> Bool {
  let eqs: ref<EquipmentSystem> = GameInstance.GetScriptableSystemsContainer(this.GetGame()).Get(n"EquipmentSystem") as EquipmentSystem;
  if !IsDefined(eqs) { return false; }
  let data: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(this);
  if IsDefined(data) {
    data.m_ivhSwitchPending = false;
    data.m_ivhOwnHeals += 1;
  }
  let flash: ref<DPADActionPerformed> = new DPADActionPerformed();
  flash.action = EHotkey.DPAD_UP;
  flash.successful = true;
  GameInstance.GetUISystem(this.GetGame()).QueueEvent(flash);
  let request: ref<EquipmentSystemWeaponManipulationRequest> = new EquipmentSystemWeaponManipulationRequest();
  request.owner = this;
  request.requestType = EquipmentManipulationAction.RequestConsumable;
  eqs.QueueRequest(request);
  return true;
}

// ROUTE B (2026-12-06): heal directly with the item's own action, the way the game's UseConsumableEffector does
// (game-2.5.reds:337441-337469): no Consumable states, so no animation on the VR arm, no item popped into the
// hand, and the heal lands at once instead of at the cast point. Route A (IVHRequestHeal, above) ran the game's own
// steps and showed its visuals on the arm (step 1 test, 2026-12-06), which is why this replaced it.
//   * Blood Pump (Cyb_HealingAbility): its "Use" action (CyberwareAction.UseBloodPump); MaxDoc / Bounce Back: their
//     "UseHealCharge" action, the one the game's own heal runs at its cast point (:567803-567804).
//   * The action's own IsPossible check is kept, as ItemActionsHelper.ProcessItemAction does (:105360-105376).
//   * The one thing the skipped states did that perks need: PlayerPerkData.StartedUsingHealingItemOrCyberware +1
//     (:566971-566985), done here for MaxDoc / Bounce Back only; the game's Blood Pump heal never adds it.
//     UsedHealingItemOrCyberware needs nothing: the action's status effect counts it (:52865, :53215-53224).
//   * Items.Old_Inhaler / Old_Injector are consumed instead of spending a charge, as the game does (:567798-567801).
// Returns false (and heals nothing) when there is no healing item or its action refuses.
@addMethod(PlayerPuppet)
public func IVHHealDirect() -> Bool {
  let game: GameInstance = this.GetGame();
  let data: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(this);
  if !IsDefined(data) { return false; }
  let item: ItemID = data.GetActiveConsumable();
  if !ItemID.IsValid(item) { return false; }
  data.m_ivhSwitchPending = false;

  let isPump: Bool = Equals(RPGManager.GetItemType(item), gamedataItemType.Cyb_HealingAbility);

  if ItemID.IsOfTDBID(item, t"Items.Old_Inhaler") || ItemID.IsOfTDBID(item, t"Items.Old_Injector") {
    this.IVHCountHealStart();
    ItemActionsHelper.ConsumeItem(this, item, false);
  } else {
    let record: wref<ObjectAction_Record>;
    if isPump {
      record = ItemActionsHelper.GetUseAction(item);
    } else {
      record = ItemActionsHelper.GetUseHealChargeAction(item);
    }
    if !IsDefined(record) { return false; }
    let action: ref<BaseItemAction> = ItemActionsHelper
      .SetupItemAction(game, this, RPGManager.GetItemData(game, this, item), record.GetID(), true);
    if !IsDefined(action) || !action.IsPossible(this, record) { return false; }
    // Counted only once the heal will happen, and before it, as the game's startup step does.
    if !isPump { this.IVHCountHealStart(); }
    action.ProcessRPGAction(game);
  }

  data.m_ivhOwnHeals += 1;
  let flash: ref<DPADActionPerformed> = new DPADActionPerformed();
  flash.action = EHotkey.DPAD_UP;
  flash.successful = true;
  GameInstance.GetUISystem(game).QueueEvent(flash);
  return true;
}

// The perk counter the game's heal startup adds to (game-2.5.reds:566971-566985).
@addMethod(PlayerPuppet)
private func IVHCountHealStart() {
  let perks: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGame()).Get(GetAllBlackboardDefs().PlayerPerkData);
  if !IsDefined(perks) { return; }
  perks.SetUint(
    GetAllBlackboardDefs().PlayerPerkData.StartedUsingHealingItemOrCyberware,
    perks.GetUint(GetAllBlackboardDefs().PlayerPerkData.StartedUsingHealingItemOrCyberware) + 1u
  );
}

// Heal requests held back after a wheel switch, since the game started.
@addMethod(PlayerPuppet)
public func IVHWheelSkips() -> Int32 {
  let data: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(this);
  return IsDefined(data) ? data.m_ivhWheelSkips : -1;
}

// The item on the heal button when the last request was held back.
@addMethod(PlayerPuppet)
public func IVHLastSkipped() -> String {
  let data: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(this);
  return IsDefined(data) ? data.m_ivhLastSkipped : "";
}

// D-pad heals blocked by the "D-pad heals" setting, since the game started.
@addMethod(PlayerPuppet)
public func IVHDpadBlocked() -> Int32 {
  let data: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(this);
  return IsDefined(data) ? data.m_ivhDpadBlocked : -1;
}

// Heals this mod has requested, since the game started.
@addMethod(PlayerPuppet)
public func IVHOwnHeals() -> Int32 {
  let data: ref<EquipmentSystemPlayerData> = EquipmentSystem.GetData(this);
  return IsDefined(data) ? data.m_ivhOwnHeals : -1;
}
