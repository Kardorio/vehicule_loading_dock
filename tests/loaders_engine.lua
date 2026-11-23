
local D = defines.direction
local outward = {[D.north] = {0, -1}, [D.east] = {1, 0}, [D.south] = {0, 1}, [D.west] = {-1, 0}}
local opposite = {[D.north] = D.south, [D.east] = D.west, [D.south] = D.north, [D.west] = D.east}

local function check(condition, message)
  assert(condition, 'VLD LOADERS: ' .. message)
  log('VLD LOADERS PASS ' .. message)
end

script.on_init(function()
  Docks.initialize()
  local surface = game.surfaces.nauvis
  surface.request_to_generate_chunks({30, 0}, 4)
  surface.force_generate_chunk_requests()
  for _, entity in pairs(surface.find_entities_filtered {area = {{-20, -20}, {80, 20}}}) do
    if entity.type ~= 'character' then entity.destroy() end
  end
  storage.cases = {}
  for i, direction in ipairs {D.north, D.east, D.south, D.west} do
    local centre = {x = (i - 1) * 20, y = 0}
    local dock = surface.create_entity {name = 'vehicle-loading-dock', position = centre,
      direction = direction, force = 'player'}
    Docks.on_built {entity = dock}
    local stock = storage.docks[dock.unit_number].inventory_entity.get_inventory(defines.inventory.chest)
    stock.insert {name = 'copper-plate', count = 500}
    local out, side = outward[direction], {outward[direction][2], outward[direction][1]}
    for _, spec in ipairs {{kind = 'input', shift = -1.5, facing = opposite[direction]},
      {kind = 'output', shift = 1.5, facing = direction}} do
      local loader = surface.create_entity {name = 'aai-loader', force = 'player', raise_built = true,
        position = {x = centre.x + out[1] * 4.5 + side[1] * spec.shift, y = centre.y + out[2] * 4.5 + side[2] * spec.shift},
        direction = spec.facing, type = spec.kind}
      check(loader ~= nil, 'loader placed against the strip, ' .. spec.kind .. ' direction ' .. direction)
      for _, pipe in pairs(surface.find_entities_filtered {name = 'aai-loader-pipe', position = loader.position, radius = 0.1}) do
        pipe.insert_fluid {name = 'lubricant', amount = 100}
      end
      storage.cases[#storage.cases + 1] = {direction = direction, kind = spec.kind, loader = loader, stock = stock}
    end
  end
end)

script.on_event(defines.events.on_tick, function(event)
  for _, case in ipairs(storage.cases) do
    if case.kind == 'input' and event.tick < 600 then
      for index = 1, 2 do
        local line = case.loader.get_transport_line(index)
        if line.can_insert_at_back() then line.insert_at_back {name = 'iron-plate', count = 1} end
      end
    end
  end
  if event.tick ~= 700 then return end
  for _, case in ipairs(storage.cases) do
    local label = case.kind .. ' direction ' .. case.direction
    local target = case.loader.loader_container
    check(target and target.name == 'vld-inventory', 'loader targets the dock stock, ' .. label)
    if case.kind == 'input' then
      check(case.stock.get_item_count('iron-plate') > 0, 'input loader fills the dock stock, ' .. label)
    else
      local line = case.loader.get_transport_line(1).get_item_count() + case.loader.get_transport_line(2).get_item_count()
      check(line > 0 and case.stock.get_item_count('copper-plate') < 500, 'output loader empties the dock stock, ' .. label)
    end
  end
  helpers.write_file('vld-loaders-result.txt', 'VLD LOADERS OK\n')
  log('VLD LOADERS OK')
end)
