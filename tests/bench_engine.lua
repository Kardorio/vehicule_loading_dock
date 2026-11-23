
-- VLD_BENCH_SCENARIO is prepended by tests/bench.py: "parked" or "idle".
script.on_init(function()
  Docks.initialize()
  local surface = game.surfaces.nauvis
  surface.request_to_generate_chunks({55, 55}, 5)
  surface.force_generate_chunk_requests()
  for _, entity in pairs(surface.find_entities_filtered {area = {{-20, -20}, {130, 130}}}) do
    if entity.type ~= 'character' then entity.destroy() end
  end
  local tiles = {}
  for x = -20, 130 do for y = -20, 130 do tiles[#tiles + 1] = {name = 'refined-concrete', position = {x, y}} end end
  surface.set_tiles(tiles)
  local generator = surface.create_entity {name = 'electric-energy-interface', position = {-10, -10}, force = 'player'}
  generator.electric_buffer_size = 1e12
  generator.power_production = 1e9
  generator.energy = 1e12
  surface.create_entity {name = 'substation', position = {-6, -6}, force = 'player'}
  for i = 0, 9 do for j = 0, 9 do
    local x, y = i * 11, j * 11
    surface.create_entity {name = 'substation', position = {x + 5, y + 5}, force = 'player'}
    if i == 0 then surface.create_entity {name = 'substation', position = {x - 6, y + 5}, force = 'player'} end
    if j == 0 then surface.create_entity {name = 'substation', position = {x + 5, y - 6}, force = 'player'} end
    local entity = surface.create_entity {name = 'vehicle-loading-dock', position = {x, y},
      direction = defines.direction.north, force = 'player'}
    Docks.on_built {entity = entity, tags = {vld = {load_filters = {'iron-plate'}, unload_filters = {'copper-plate'}}}}
    storage.docks[entity.unit_number].inventory_entity.get_inventory(defines.inventory.chest)
      .insert {name = 'iron-plate', count = 10000}
    if VLD_BENCH_SCENARIO == 'parked' then
      local car = surface.create_entity {name = 'car', position = {x, y + 1}, force = 'player'}
      car.get_inventory(defines.inventory.car_trunk).insert {name = 'iron-plate', count = 8000}
    end
  end end
end)

script.on_event(defines.events.on_tick, function(event)
  if event.tick ~= 300 then return end
  local ready = 0
  for _, dock in pairs(storage.docks) do
    if dock.status == 'ready' then ready = ready + 1 end
  end
  local expected = VLD_BENCH_SCENARIO == 'parked' and 100 or 0
  assert(table_size(storage.docks) == 100 and ready == expected,
    'VLD BENCH: unexpected setup, docks=' .. table_size(storage.docks) .. ' ready=' .. ready)
  log('VLD BENCH READY ' .. VLD_BENCH_SCENARIO)
end)
