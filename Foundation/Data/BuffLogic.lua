local _, ns = ...
---@class BR
local BR = ns

-- The logic of the reminders that need more than a short helper. Each feature file adds
-- one table, named like the file, and the definition in the buff table reads it.

---@class BuffLogic
---@field Ammo AmmoLogic
---@field Blessings BlessingsLogic
---@field Camp CampLogic
---@field DemonSetup DemonSetupLogic
---@field Elixirs ElixirsLogic
---@field PaladinAuras PaladinAurasLogic
---@field PetFeeding PetFeedingLogic
---@field PoisonAuras PoisonAurasLogic
---@field Poisons PoisonsLogic
---@field Scrolls ScrollsLogic
---@field ShamanImbue ShamanImbueLogic
---@field SleepingBag SleepingBagLogic
---@field Tracking TrackingLogic
---@field WarlockStones WarlockStonesLogic
BR.BuffLogic = {}
