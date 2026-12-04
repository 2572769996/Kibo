-- Run with a stock Lua runtime. Game access is replaced only at the scan boundary.
assert(loadfile('src/lua/capture.lua'))()
local S = __kibo_capture
assert(type(S.setInputs) == 'function', 'capture inputs need a separate change-only update')
local points = {}
for i = 1, 600 do points[i] = string.format('pet%d|%d|0|0|%d|map', i, i, i) end
points = table.concat(points, '\n')
S.setInputs('pet1\npet2', points, '100,200')
assert(#S.points == 600 and #S.wanted == 2 and S.allowBalls[100])
local parsed, wanted, balls = S.points, S.wanted, S.allowBalls
for i = 1, 100 do S.setInputs(nil, nil, nil) end
assert(S.points == parsed and S.wanted == wanted and S.allowBalls == balls)
S.setInputs('pet1\npet2', points, '100,200')
assert(S.points == parsed and S.wanted == wanted and S.allowBalls == balls)
S.toastFiltered = true
local function tick(targets, data)
  return S.tick(0,35,5,12,true,15,true,false,targets,data,0,0,0,1.5,3,false,'100,200',true,true)
end
assert(type(tick(nil,nil)) == 'string')
assert(S.points == parsed and S.wanted == wanted and S.allowBalls == balls)
S.tick(0,35,5,12,true,15,true,false,nil,nil,0,0,0,1.5,3,false,'100,200',true,true,
  true,false,true,true,false,true,false)
assert(S.killNonSpecial == true, 'kill non-special setting must reach Lua')
assert(S.killDexFull == false, 'kill full-dex setting must reach Lua')
assert(S.mapUnfilled == true, 'map-unfilled setting must reach Lua')
assert(S.requireCatchable == true, 'catchable precheck setting must reach Lua')
assert(S.muteAllToasts == false, 'toast mute setting must reach Lua')
assert(S.killOthers == true, 'kill-others setting must reach Lua')
assert(S.killSkipUnfilled == false, 'kill skip-unfilled setting must reach Lua')
S.uiRows, S.scanJob = {{name='stale'}}, {index=3}
S.scanCache, S.snapCache = {rows={{name='stale'}}}, {rows={{name='stale'}}}
S.refreshUi()
assert(S.uiRows == nil and S.scanJob == nil, 'manual refresh must discard cached rows and scan work')
assert(next(S.scanCache) == nil and next(S.snapCache) == nil, 'manual refresh must clear scan caches')
assert(S.uiScanRequested == true, 'manual refresh must scan even when auto-capture is disabled')
S.stop()
S.setInputs(nil, nil, nil)
assert(#S.wanted == 2, 're-enabling must preserve configured targets')
S.setInputs('', '', '')
assert(#S.points == 0 and #S.wanted == 0 and S.allowAllBalls)

local function upvalue(fn, name, value)
  for i = 1, 100 do
    local key, old = debug.getupvalue(fn, i)
    if not key then break end
    if key == name then
      if value ~= nil then debug.setupvalue(fn, i, value) end
      return old
    end
  end
  error('missing upvalue ' .. name)
end
local scan = upvalue(S.snapshot, 'scanNear')
local rowFromHandle = upvalue(scan, 'rowFromHandle')
local specialKind = upvalue(rowFromHandle, 'specialKind')
local expectedSpecial = {'异色', '闪光', '闪光异色', '星彩', '闪光星彩'}
for kind, expected in ipairs(expectedSpecial) do
  assert(specialKind({SpecialTypeParam=kind}) == expected,
    'JP SpecialTypeParam ' .. kind .. ' should be protected as ' .. expected)
end
assert(specialKind({IsFlash=true}) == '闪光', 'IsFlash fallback should be protected')
assert(specialKind({SpecialParam=1}) == '特殊', 'SpecialParam fallback should be protected')
assert(specialKind({}, '★JP special') == '特殊', 'star-prefixed JP names should be protected')
local clock, city, built = 0, 1, 0
local list = { Count = 125 }
for i = 0, 124 do list[i] = i end
upvalue(scan, 'now', function() return clock end)
upvalue(scan, 'worldId', function() return city end)
upvalue(scan, 'playerPosition', function() return {x=0,y=0,z=0} end)
upvalue(scan, 'entityManager', function() return {GetAllMonsters=function() return list end} end)
upvalue(scan, 'entityOf', function(id) return {}, {GetPosition=function() return {x=id,y=0,z=0} end} end)
upvalue(scan, 'rowFromHandle', function(id)
  built = built + 1
  return {name='pet'..id, entity_id=id+1, pet_id=0, x=id,y=0,z=0,distance=id}
end)
S.scanCache, S.scanJob = {}, nil
local rows
for i = 1, 100 do
  local before = built
  rows = scan(200)
  assert(built-before <= 4, 'one scan slice built too many expensive rows')
  clock = clock + 0.01
  if not S.scanJob then break end
end
assert(not S.scanJob, 'incremental scan did not finish')
local found = false
for _, row in ipairs(rows) do if row.entity_id == 125 then found = true end end
assert(found, 'objects after the former first-60 limit must be discoverable')
clock = clock + 3
scan(200)
assert(S.scanJob, 'refresh should run incrementally')
city = 2
list = {Count=1, [0]=42}
rows = scan(200)
assert(#rows == 1 and rows[1].entity_id == 43, 'previous-world rows leaked')
print('capture performance regressions passed')
