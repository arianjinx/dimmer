---- MODULE Duty ----
(* Dimmer's controller as the main thread runs it. Each action is one AppKit callback, which
   runs to the end before the next one starts, so each is one step here.
   apps/app/Sources/Dimmer/Controller.swift: Controller.start, dockChanged, perform, setBrightness, setRecording, render.
   apps/app/Sources/Dimmer/Overlays.swift: render(alpha:), screensChanged, rebuild.
   apps/app/Sources/ShadeCore/Shade.swift: Duty and Shade.
   The window server is the environment: it changes the active screens at any time, moves the
   windows of a screen that went away, and posts didChangeScreenParameters for later. *)
EXTENDS FiniteSets, Naturals

CONSTANTS Externals
Builtin == "builtin"
Screens == {Builtin} \cup Externals
None == "none"
Full == 3
Levels == 1..Full

VARIABLES
  showAlways, \* Store.showAlways, fixed for a launch
  active,     \* the screens the window server shows now
  pending,    \* a didChangeScreenParameters notification waits on the main queue
  docked,     \* Duty.docked: "closed" for true, "open" for false, None before the first non-empty list
  recording,  \* Duty.recording: the settings window is recording a shortcut
  registered, \* Hotkeys holds live Carbon registrations
  menu,       \* the StatusMenu, and so the status item, exists
  level,      \* Shade.brightness, as a level; Full is 100%
  enabled,    \* Shade.isEnabled
  dim,        \* Overlays.alpha > 0.001, the alpha Overlays last rendered
  built,      \* the screens Overlays.rebuild made a window for
  at,         \* the screen each built window sits on now, or None
  shown       \* the built windows ordered in

vars == <<showAlways, active, pending, docked, recording, registered, menu, level, enabled, dim, built, at, shown>>

OnDuty == showAlways \/ docked = "closed"
HotkeysLive == OnDuty /\ ~recording
NeedsOverlay == enabled /\ level < Full
ShadeAlpha(d, lvl, en) == d /\ en /\ lvl < Full

(* Overlays.render(alpha:) given the alpha the controller asks for. *)
Render(a) ==
  /\ dim' = a
  /\ IF ~a THEN shown' = {} /\ UNCHANGED <<built, at>>
     ELSE IF built = {} THEN built' = active /\ at' = [s \in active |-> s] /\ shown' = active
     ELSE shown' = built /\ UNCHANGED <<built, at>>

(* The state right after Controller.start, which runs dockChanged before app.run, so no other
   callback can come first. *)
Init ==
  /\ showAlways \in BOOLEAN
  /\ active \in SUBSET Screens
  /\ pending = FALSE
  /\ docked = IF active = {} THEN None ELSE IF Builtin \in active THEN "open" ELSE "closed"
  /\ recording = FALSE
  /\ level \in Levels
  /\ enabled \in BOOLEAN
  /\ menu = OnDuty
  /\ registered = OnDuty
  /\ dim = ShadeAlpha(OnDuty, level, enabled)
  /\ built = IF dim THEN active ELSE {}
  /\ at = [s \in built |-> s]
  /\ shown = built

(* The window server moves the windows of a screen that went away onto one that is left. *)
Move(gone, left) ==
  \E target \in (IF left = {} THEN {None} ELSE left) :
    at' = [w \in built |-> IF at[w] \in gone THEN target ELSE at[w]]

ScreensBecome(next) ==
  /\ next # active
  /\ active' = next
  /\ pending' = TRUE
  /\ Move(active \ next, next)
  /\ UNCHANGED <<showAlways, docked, recording, registered, menu, level, enabled, dim, built, shown>>

(* A sleeping display is not active, and AppKit posts no didChangeScreenParameters when one sleeps
   or wakes. NSWorkspace posts screensDidWake on wake, and Controller.start runs the same observer
   for it, so a wake leaves the same notification waiting. *)
DisplaySleep ==
  /\ active # {}
  /\ active' = {}
  /\ UNCHANGED <<showAlways, pending, docked, recording, registered, menu, level, enabled, dim, built, at, shown>>
DisplayWake(next) ==
  /\ active = {}
  /\ next # {}
  /\ active' = next /\ pending' = TRUE
  /\ UNCHANGED <<showAlways, docked, recording, registered, menu, level, enabled, dim, built, at, shown>>

LidOpen == Builtin \notin active /\ ScreensBecome(active \cup {Builtin})
LidClose == Builtin \in active /\ ScreensBecome(active \ {Builtin})
Plug(e) == e \notin active /\ ScreensBecome(active \cup {e})
Unplug(e) == e \in active /\ ScreensBecome(active \ {e})

(* The notification observer in Controller.start: dockChanged, then overlays.screensChanged.
   dockChanged keeps the last lid state on an empty list, and when duty flips it rebuilds the
   menu, re-registers the shortcuts and renders. screensChanged drops every window and renders
   again at the alpha Overlays last had. *)
Notify ==
  /\ pending
  /\ pending' = FALSE
  /\ docked' = IF active = {} THEN docked ELSE IF Builtin \in active THEN "open" ELSE "closed"
  /\ LET onDuty == showAlways \/ docked' = "closed"
         flips == onDuty # menu
         a == IF flips THEN ShadeAlpha(onDuty, level, enabled) ELSE dim
     IN /\ menu' = onDuty
        /\ registered' = IF flips THEN onDuty /\ ~recording ELSE registered
        /\ dim' = a
        /\ IF a THEN built' = active /\ at' = [s \in active |-> s] /\ shown' = active
           ELSE built' = {} /\ at' = [s \in {} |-> s] /\ shown' = {}
  /\ UNCHANGED <<showAlways, active, recording, level, enabled>>

(* Controller.perform from a Carbon hotkey; it fires only while registered. *)
Hotkey(action) ==
  /\ registered
  /\ CASE action = "toggle" -> enabled' = ~enabled /\ level' = level
       [] action = "brighter" -> enabled' = TRUE /\ level' = IF level < Full THEN level + 1 ELSE Full
       [] action = "dimmer" -> enabled' = TRUE /\ level' = IF level > 1 THEN level - 1 ELSE 1
  /\ Render(ShadeAlpha(OnDuty, level', enabled'))
  /\ UNCHANGED <<showAlways, active, pending, docked, recording, registered, menu>>

(* The menu slider and a scroll over the icon: Controller.setBrightness. *)
SetLevel(l) ==
  /\ menu
  /\ level' = l /\ enabled' = TRUE
  /\ Render(ShadeAlpha(OnDuty, l, TRUE))
  /\ UNCHANGED <<showAlways, active, pending, docked, recording, registered, menu>>

(* The Dim Screens menu item: Controller.perform(.toggle). *)
MenuToggle ==
  /\ menu
  /\ enabled' = ~enabled /\ level' = level
  /\ Render(ShadeAlpha(OnDuty, level, ~enabled))
  /\ UNCHANGED <<showAlways, active, pending, docked, recording, registered, menu>>

(* SettingsWindow.record and stopRecording call Controller.setRecording. The window can stay
   open after Dimmer goes off duty, so recording may start or stop in any state. *)
SetRecording(on) ==
  /\ recording # on
  /\ recording' = on
  /\ registered' = (OnDuty /\ ~on)
  /\ UNCHANGED <<showAlways, active, pending, docked, menu, level, enabled, dim, built, at, shown>>

Next ==
  \/ LidOpen \/ LidClose
  \/ \E e \in Externals : Plug(e) \/ Unplug(e)
  \/ DisplaySleep
  \/ \E next \in SUBSET Screens : DisplayWake(next)
  \/ Notify
  \/ \E action \in {"toggle", "brighter", "dimmer"} : Hotkey(action)
  \/ \E l \in Levels : SetLevel(l)
  \/ MenuToggle
  \/ \E on \in BOOLEAN : SetRecording(on)

Spec == Init /\ [][Next]_vars

----
(* The properties. "Settled" means the main thread has handled every screen change and a
   screen is on: the state a person sees once the window server and Dimmer agree. *)
Settled == ~pending /\ active # {}

TypeOK ==
  /\ docked \in {"closed", "open", None}
  /\ built \subseteq Screens
  /\ shown \subseteq built
  /\ \A w \in built : at[w] \in Screens \cup {None}

(* The shortcuts never swallow keys while Dimmer is off duty or the recorder listens. *)
ShortcutsOnlyOnDuty == registered => (OnDuty /\ ~recording)

(* The icon shows exactly while Dimmer is on duty. *)
IconOnlyOnDuty == menu = OnDuty

(* Nothing stays on screen when nothing should be dimmed. *)
NoShadeWhenUndimmed == ~(OnDuty /\ NeedsOverlay) => shown = {}

(* Once settled, Dimmer knows whether the lid is closed. *)
KnowsTheLid == Settled => (docked = "closed") = (Builtin \notin active)

(* Once settled, the laptop's own screen never carries a shade, unless showAlways asks for it. *)
LaptopNeverShaded == (Settled /\ ~showAlways) => \A w \in shown : at[w] # Builtin

(* Once settled and dimming, every active screen has a shade, including one just plugged in. *)
EveryScreenShaded == (Settled /\ OnDuty /\ NeedsOverlay) => \A s \in active : \E w \in shown : at[w] = s
====
