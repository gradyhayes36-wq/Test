# Sturdy Truck Beds (Project Zomboid)

Damage no longer shrinks the trunk of 2-seat pickups, step vans and Valuline cargo vans.

## Why
Vanilla declares `TruckBed`/`TruckBedOpen` with `conditionAffectsCapacity = true`, so every
install, repair or rear-end hit rescales the bed with `VehiclePart.getNumberByCondition`
(a 130-unit Valuline bed at 0% condition holds about 26). Seats have no such penalty, so a
6-seat van with seats installed beats the louder 2-seaters. This mod removes the penalty for
the 2-seaters only.

## What is affected
Any vehicle script whose name starts with `PickUp`, `StepVan` or `Van` **and** has 2 or fewer
seats: PickUpTruck/PickUpVan and their Lights/Mccoy/Fire/Police variants, StepVan and its
liveries, Van and its liveries (Spiffo, Radio, Transit, ...). The 6-seat `VanSeats` and other
multi-seat vehicles keep vanilla behaviour. Tune `Prefixes` / `MaxSeats` at the top of the Lua.

## How
- Patches the loaded vehicle scripts in place (`VehicleScript:Load` merges into the existing
  part) to set `conditionAffectsCapacity = false`. No vanilla files are overwritten, so it
  stays compatible with other vehicle mods.
- Swaps the bed's container access test for a wrapper that first restores full capacity and
  then calls the vanilla test. Beds already shrunk in an existing save fix themselves the
  first time they are opened.

## Install
Copy `Contents/mods/SturdyTruckBeds` into `~/Zomboid/mods/` (or upload the
`SturdyTruckBeds` folder to the Workshop). The same folder works on Build 41 (root
`mod.info` + `media/`) and Build 42 (`42/` + `common/`). Safe to add to an existing save.
