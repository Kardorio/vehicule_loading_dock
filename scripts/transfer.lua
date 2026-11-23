local Constants = require('scripts.constants')
local Transfer = {}

-- LuaInventory.insert applies slot filters, quality comparators and the red bar engine-side,
-- and copies the stack with its tags and spoilage: one call per source stack.
function Transfer.transfer_item(source_inventory, destination_inventory, item_name)
  local transferred = 0
  for source_index = 1, #source_inventory do
    local source = source_inventory[source_index]
    if source.valid_for_read and source.name == item_name then
      local inserted = destination_inventory.insert(source)
      if inserted > 0 then
        source.count = source.count - inserted
        transferred = transferred + inserted
      end
    end
  end
  return transferred
end

local function transfer_filters(source, destination, filters)
  local present
  local count, seen = 0, {}
  for index = 1, Constants.filter_count do
    local item_name = filters[index]
    if item_name and not seen[item_name] then
      seen[item_name] = true
      if not present then
        present = {}
        for _, stack in pairs(source.get_contents()) do present[stack.name] = true end
      end
      if present[item_name] then
        count = count + Transfer.transfer_item(source, destination, item_name)
      end
    end
  end
  return count
end

function Transfer.transfer_from_vehicle(dock_inventory, vehicle_inventory, filters)
  return transfer_filters(vehicle_inventory, dock_inventory, filters)
end

function Transfer.transfer_to_vehicle(dock_inventory, vehicle_inventory, filters)
  return transfer_filters(dock_inventory, vehicle_inventory, filters)
end

function Transfer.run(dock_inventory, vehicle_inventory, configuration)
  local count = Transfer.transfer_from_vehicle(dock_inventory, vehicle_inventory, configuration.unload_filters)
  return count + Transfer.transfer_to_vehicle(dock_inventory, vehicle_inventory, configuration.load_filters)
end

return Transfer
