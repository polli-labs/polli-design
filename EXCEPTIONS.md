# Exceptions

Every place an app departs from a PolliDesign token or part, and why. Caleb,
2026-12-02: "they should share ui kit/framework/design language for that
matter too; with exceptions rare and loudly noted per-app."

An entry names the app, the token or part, what the app does instead, the
reason, and the issue that decided it. An entry with no current reason is
removed, and the app goes back to the package.

| App | Token or part | Instead | Why | Decided on |
|---|---|---|---|---|
| Scrap | `Palette` in the recording overlays (`AreaPicker`, `InputOverlay`) | Fixed black dimming and key labels, white outlines, white, orange and teal click rings, yellow marks | They draw over any screen and are burned into videos watched in either appearance, so they need fixed contrast, not the window palette. Scrap's own windows and menu bar mark use the package | PL-1610 |
