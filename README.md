# Dr.Zone: Seaside

En spillbar **3D top-down action-prototype** i Godot 4 satt i Dr.Zone- og Seaside-universet.

- **Spill direkte i nettleseren:** https://drtassen.github.io/drzone-seaside/
- **Motor:** Godot 4.4+ (GL Compatibility / WebGL 2.0, enkelttrådet WebAssembly)

## Kontroller
- **WASD / Piltaster:** Beveg Dr.Zone langs Seaside-promenaden og stranda
- **Venstreklikk / J / F:** Resonans-puls mot Støy-skyggene
- **Mellomrom / Shift:** Dash med korte i-frames
- **Q / Høyreklikk:** 12-toners Torus-spesialangrep (når ladningen når 100 %)
- **E / Enter:** Samhandle / gå videre i dialog
- **R:** Start på nytt

## Prosjektstruktur
- `data/seaside_action.json` — datadrevet dialog, bølgeoppsett og spillverdier
- `scenes/` — `Main3D.tscn`, `Player3D.tscn`, `DialogueBox.tscn`
- `scripts/` — bevegelse, kamp, prosedural 3D-grafikk for Dr.Zone og Seaside-promenaden
- `tests/` — automatiserte headless-verifiseringstester for Godot 4
- `docs/` — ferdig Web/HTML5-eksport publisert på GitHub Pages
