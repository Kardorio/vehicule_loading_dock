local name = require("scripts.constants").name

-- Unlocked in final-fixes because overhauls such as Factorio+ replace automobilism's effect list.
local technology = data.raw.technology.automobilism
if technology then
  technology.effects = technology.effects or {}
  table.insert(technology.effects, {type = "unlock-recipe", recipe = name})
else
  data.raw.recipe[name].enabled = true
end
