--***********************************************************
--  Sturdy Truck Beds
--  2-seat pickups, step vans and Valuline cargo vans keep
--  their full trunk capacity no matter how damaged the bed is.
--
--  How vanilla works: the TruckBed / TruckBedOpen parts are
--  declared with `conditionAffectsCapacity = true`. Every time
--  the bed is installed, repaired or hit from behind, Java calls
--  VehiclePart.doInventoryItemStats(), which scales the capacity
--  down with condition (down to ~20% at 0 condition).
--
--  What this mod does:
--   1. Patches the vehicle scripts in place so those parts have
--      `conditionAffectsCapacity = false` (seats already behave
--      this way). Future damage no longer shrinks the bed.
--   2. Points the bed's container access test at a thin wrapper
--      that first restores full capacity, then defers to the
--      vanilla test. This repairs beds that were already shrunk
--      in an existing save the next time anyone opens them.
--***********************************************************

SturdyTruckBeds = SturdyTruckBeds or {}

-- Script names starting with any of these are candidates.
-- Covers vanilla variants too (PickUpTruckLights, PickUpVanMccoy,
-- StepVanMail, Van_Transit, VanSpiffo, ...).
SturdyTruckBeds.Prefixes = { "PickUp", "StepVan", "Van" }

-- Only vehicles with this many seats or fewer are affected, so the
-- 6-seat Valuline (VanSeats), ambulances etc. keep vanilla behaviour.
SturdyTruckBeds.MaxSeats = 2

-- Bed part id -> vanilla access test it normally uses.
SturdyTruckBeds.BedParts = {
	TruckBed     = "TruckBed",
	TruckBedOpen = "TruckBedOpen",
}

local function startsWithAny(name, prefixes)
	for _, p in ipairs(prefixes) do
		if string.sub(name, 1, #p) == p then return true end
	end
	return false
end

function SturdyTruckBeds.isEligible(script)
	if not script then return false end
	local name = script:getName()
	if not name or not startsWithAny(name, SturdyTruckBeds.Prefixes) then return false end
	if script:getPassengerCount() > SturdyTruckBeds.MaxSeats then return false end
	return true
end

-- Put a damaged bed back to the full capacity its item was built with.
function SturdyTruckBeds.restore(part)
	if not part then return end
	local item = part:getInventoryItem()
	local container = part:getItemContainer()
	if not item or not container then return end
	local full = item:getMaxCapacity()
	if full and full > 0 and container:getCapacity() < full then
		part:setContainerCapacity(full)
	end
end

-- Container access tests referenced from the patched scripts.
-- They restore capacity, then defer to the vanilla test, looked up at
-- call time so load order of Vehicles.lua does not matter.
SturdyTruckBeds.ContainerAccess = {}
for partId, vanillaTest in pairs(SturdyTruckBeds.BedParts) do
	SturdyTruckBeds.ContainerAccess[partId] = function(vehicle, part, chr)
		SturdyTruckBeds.restore(part)
		local fn = Vehicles and Vehicles.ContainerAccess and Vehicles.ContainerAccess[vanillaTest]
		if fn then return fn(vehicle, part, chr) end
		return true
	end
end

function SturdyTruckBeds.patchScripts()
	local scripts = getScriptManager():getAllVehicleScripts()
	if not scripts then return end
	local count = 0
	for i = 0, scripts:size() - 1 do
		local script = scripts:get(i)
		if SturdyTruckBeds.isEligible(script) then
			local body = ""
			for partId, _ in pairs(SturdyTruckBeds.BedParts) do
				if script:getPartById(partId) then
					body = body .. string.format(
						"part %s { container { conditionAffectsCapacity = false, test = SturdyTruckBeds.ContainerAccess.%s, } } ",
						partId, partId)
				end
			end
			if body ~= "" then
				local ok, err = pcall(function()
					script:Load(script:getName(), "vehicle " .. script:getName() .. " { " .. body .. "}")
				end)
				if ok then
					count = count + 1
				else
					print("[SturdyTruckBeds] failed to patch " .. tostring(script:getFullName()) .. ": " .. tostring(err))
				end
			end
		end
	end
	if count > 0 then
		print("[SturdyTruckBeds] patched " .. count .. " vehicle script(s)")
	end
end

-- Scripts can be (re)loaded at different points in SP, MP client and
-- dedicated server; patching is idempotent, so hook every safe point.
Events.OnGameBoot.Add(SturdyTruckBeds.patchScripts)
Events.OnInitWorld.Add(SturdyTruckBeds.patchScripts)
