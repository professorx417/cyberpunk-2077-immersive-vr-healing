// THE SETTINGS (Mod Settings > Immersive VR Healing), 2026-12-06. vr-world-ui's pattern (its Settings.reds): one
// ScriptableService class; with Mod Settings installed it shows these fields in its menu and fills in the player's
// choices (saved in Mod Settings' user.ini under [ImmersiveVRHealing.ImmersiveVRHealingSettings], so the class and field
// names must not change); without it, the defaults below apply. Changes apply as soon as the game is unpaused.
//
// The CET side reads the fields every half second (modules\settings.lua) through
// GameInstance.GetScriptableServiceContainer().GetService(n"ImmersiveVRHealing.ImmersiveVRHealingSettings").
// Distances are in centimetres here (the menu's units) and turned into metres there. Steps are coarse on purpose:
// menu sliders are fiddly in VR.
module ImmersiveVRHealing

public class ImmersiveVRHealingSettings extends ScriptableService {
  // ---- Feel
  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Feel")
  @runtimeProperty("ModSettings.category.order", "0")
  @runtimeProperty("ModSettings.order", "10")
  @runtimeProperty("ModSettings.displayName", "Vibration hints")
  @runtimeProperty("ModSettings.description", "Buzz the off hand on each stage: a click when you grab, a tap when it is primed, a thump when it heals, two knocks when it can't.")
  public let buzzOn: Bool = true;

  // Read by Heal.reds (DefaultTransition.CheckActiveConsumable), not by the CET side alone: off = d-pad up no longer heals.
  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Feel")
  @runtimeProperty("ModSettings.category.order", "0")
  @runtimeProperty("ModSettings.order", "20")
  @runtimeProperty("ModSettings.displayName", "D-pad heals")
  @runtimeProperty("ModSettings.description", "On: d-pad up still heals, as in the base game. Off: only the hand gestures heal. The weapon wheel's quick heal still works.")
  public let dpadHeals: Bool = true;

  // ---- Where you grab and use
  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Where you grab and use")
  @runtimeProperty("ModSettings.category.order", "1")
  @runtimeProperty("ModSettings.order", "10")
  @runtimeProperty("ModSettings.displayName", "Chest grab reach (cm)")
  @runtimeProperty("ModSettings.description", "How near the middle of your chest the off hand must be when you squeeze the grip to take out the healing item.")
  @runtimeProperty("ModSettings.min", "6")
  @runtimeProperty("ModSettings.max", "25")
  @runtimeProperty("ModSettings.step", "1")
  public let chestReach: Float = 12.0;

  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Where you grab and use")
  @runtimeProperty("ModSettings.category.order", "1")
  @runtimeProperty("ModSettings.order", "20")
  @runtimeProperty("ModSettings.displayName", "Chest spot: forward (cm)")
  @runtimeProperty("ModSettings.description", "Move the chest spot forward (more) or back (less) if grabs at your chest are missed.")
  @runtimeProperty("ModSettings.min", "-10")
  @runtimeProperty("ModSettings.max", "10")
  @runtimeProperty("ModSettings.step", "1")
  public let chestForward: Float = 0.0;

  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Where you grab and use")
  @runtimeProperty("ModSettings.category.order", "1")
  @runtimeProperty("ModSettings.order", "30")
  @runtimeProperty("ModSettings.displayName", "Chest spot: height (cm)")
  @runtimeProperty("ModSettings.description", "Move the chest spot up (more) or down (less) if grabs at your chest are missed.")
  @runtimeProperty("ModSettings.min", "-15")
  @runtimeProperty("ModSettings.max", "15")
  @runtimeProperty("ModSettings.step", "1")
  public let chestUp: Float = 0.0;

  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Where you grab and use")
  @runtimeProperty("ModSettings.category.order", "1")
  @runtimeProperty("ModSettings.order", "40")
  @runtimeProperty("ModSettings.displayName", "Mouth reach (cm)")
  @runtimeProperty("ModSettings.description", "How near your mouth the MaxDoc must be to inhale.")
  @runtimeProperty("ModSettings.min", "8")
  @runtimeProperty("ModSettings.max", "30")
  @runtimeProperty("ModSettings.step", "1")
  public let mouthReach: Float = 17.0;

  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Where you grab and use")
  @runtimeProperty("ModSettings.category.order", "1")
  @runtimeProperty("ModSettings.order", "50")
  @runtimeProperty("ModSettings.displayName", "Bounce Back pull-away (cm)")
  @runtimeProperty("ModSettings.description", "How far the Bounce Back must be pulled from your chest before the jab back in heals.")
  @runtimeProperty("ModSettings.min", "10")
  @runtimeProperty("ModSettings.max", "40")
  @runtimeProperty("ModSettings.step", "1")
  public let pullAway: Float = 20.0;

  // ---- The panel
  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Panel")
  @runtimeProperty("ModSettings.category.order", "2")
  @runtimeProperty("ModSettings.order", "10")
  @runtimeProperty("ModSettings.displayName", "Show the panel")
  @runtimeProperty("ModSettings.description", "While a healing item is out: its name, charges, the time to the next charge, how much it heals and the next step.")
  public let panelOn: Bool = true;

  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Panel")
  @runtimeProperty("ModSettings.category.order", "2")
  @runtimeProperty("ModSettings.order", "20")
  @runtimeProperty("ModSettings.displayName", "Size beside the hand")
  @runtimeProperty("ModSettings.description", "How big the MaxDoc and Bounce Back panel is.")
  @runtimeProperty("ModSettings.min", "0.2")
  @runtimeProperty("ModSettings.max", "1.0")
  @runtimeProperty("ModSettings.step", "0.05")
  @runtimeProperty("ModSettings.dependency", "panelOn")
  public let handScale: Float = 0.5;

  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Panel")
  @runtimeProperty("ModSettings.category.order", "2")
  @runtimeProperty("ModSettings.order", "30")
  @runtimeProperty("ModSettings.displayName", "On the inside of the hand")
  @runtimeProperty("ModSettings.description", "On: the panel sits on the side toward your other hand. Off: on the outside.")
  @runtimeProperty("ModSettings.dependency", "panelOn")
  public let handInside: Bool = true;

  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Panel")
  @runtimeProperty("ModSettings.category.order", "2")
  @runtimeProperty("ModSettings.order", "40")
  @runtimeProperty("ModSettings.displayName", "Gap from the hand (cm)")
  @runtimeProperty("ModSettings.description", "How far beside the hand the MaxDoc and Bounce Back panel sits.")
  @runtimeProperty("ModSettings.min", "0")
  @runtimeProperty("ModSettings.max", "30")
  @runtimeProperty("ModSettings.step", "1")
  @runtimeProperty("ModSettings.dependency", "panelOn")
  public let handGap: Float = 12.0;

  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Panel")
  @runtimeProperty("ModSettings.category.order", "2")
  @runtimeProperty("ModSettings.order", "50")
  @runtimeProperty("ModSettings.displayName", "Blood Pump panel size")
  @runtimeProperty("ModSettings.description", "How big the Blood Pump's panel in front of your chest is.")
  @runtimeProperty("ModSettings.min", "0.3")
  @runtimeProperty("ModSettings.max", "1.2")
  @runtimeProperty("ModSettings.step", "0.05")
  @runtimeProperty("ModSettings.dependency", "panelOn")
  public let pumpScale: Float = 0.7;

  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Panel")
  @runtimeProperty("ModSettings.category.order", "2")
  @runtimeProperty("ModSettings.order", "60")
  @runtimeProperty("ModSettings.displayName", "Blood Pump panel distance (cm)")
  @runtimeProperty("ModSettings.description", "How far in front of your hand the Blood Pump's panel floats.")
  @runtimeProperty("ModSettings.min", "15")
  @runtimeProperty("ModSettings.max", "60")
  @runtimeProperty("ModSettings.step", "5")
  @runtimeProperty("ModSettings.dependency", "panelOn")
  public let pumpAhead: Float = 35.0;

  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Panel")
  @runtimeProperty("ModSettings.category.order", "2")
  @runtimeProperty("ModSettings.order", "70")
  @runtimeProperty("ModSettings.displayName", "Blood Pump panel height (cm)")
  @runtimeProperty("ModSettings.description", "How far above your hand the Blood Pump's panel floats.")
  @runtimeProperty("ModSettings.min", "-10")
  @runtimeProperty("ModSettings.max", "40")
  @runtimeProperty("ModSettings.step", "5")
  @runtimeProperty("ModSettings.dependency", "panelOn")
  public let pumpUp: Float = 10.0;

  // ---- Troubleshooting
  // Read by the CET side only (modules\settings.lua). Off: the log keeps what a bug report needs (version, settings,
  // grabs, primes, heals, failures, charges, the panel). On: also the research measurements (hand and body
  // positions, every bone on a still grip, heal amounts sampled over time); it also switches on the VR port's bone
  // capture (SetVRDiagCapture) if it is off.
  @runtimeProperty("ModSettings.mod", "Immersive VR Healing")
  @runtimeProperty("ModSettings.category", "Troubleshooting")
  @runtimeProperty("ModSettings.category.order", "3")
  @runtimeProperty("ModSettings.order", "10")
  @runtimeProperty("ModSettings.displayName", "Detailed log")
  @runtimeProperty("ModSettings.description", "Writes much more to immersive-vr-healing-live.log (hand positions, heal measurements). Leave off unless asked for it in a bug report.")
  public let detailedLog: Bool = false;

  private cb func OnInitialize() {
    ImmersiveVRHealingRegisterSettings(this);
  }

  private cb func OnUninitialize() {
    ImmersiveVRHealingUnregisterSettings(this);
  }
}

// Only these touch Mod Settings, so only they depend on it (vr-world-ui's Settings.reds, after jackhumbert's
// pattern): without Mod Settings they do nothing and the defaults above apply.
@if(ModuleExists("ModSettingsModule"))
public func ImmersiveVRHealingRegisterSettings(s: ref<IScriptable>) {
  ModSettings.RegisterListenerToClass(s);
  ModSettings.RegisterListenerToModifications(s);
}

@if(!ModuleExists("ModSettingsModule"))
public func ImmersiveVRHealingRegisterSettings(s: ref<IScriptable>) {}

@if(ModuleExists("ModSettingsModule"))
public func ImmersiveVRHealingUnregisterSettings(s: ref<IScriptable>) {
  ModSettings.UnregisterListenerToModifications(s);
  ModSettings.UnregisterListenerToClass(s);
}

@if(!ModuleExists("ModSettingsModule"))
public func ImmersiveVRHealingUnregisterSettings(s: ref<IScriptable>) {}
