-- Level Up: exportador de personagens R6/R15 v7 para o Studio Up.
-- Cria uma cópia corrigida; nunca remove nada do personagem original.
-- v7: um único arquivo .rbxm leva tudo o que o Studio Up usa:
--  - peças R6/R15, juntas Motor6D/AnimationConstraint, Attachments e Humanoid;
--  - acessórios como Accessory → Handle, presos ao corpo pela AccessoryWeld;
--  - Shirt, Pants, BodyColors e Decals;
--  - o script Animate com as animações (fall, idle, jump, run, walk) já em quadros;
--  - as malhas e as imagens guardadas dentro do arquivo (pasta LevelUpRecursos),
--    para o Studio Up montar o personagem sem baixar nada da Roblox.
-- Fica de fora o que o Studio Up não usa: outros scripts, roupas em camadas, gaiolas e animação facial.
local Selection = game:GetService("Selection")
local History = game:GetService("ChangeHistoryService")
local Assets = game:GetService("AssetService")
local Encoding = game:GetService("EncodingService")
local VERSION = "v7"
-- Ícones próprios da Level Up (enviados à Roblox). Cada botão tem o seu.
local ICONS = {
 exportar = "rbxassetid://110934319293922",
 animacoes = "rbxassetid://113176709459251",
}
local toolbar = plugin:CreateToolbar("Level Up")
local exportButton = toolbar:CreateButton("Exportar personagem", "Gera uma cópia corrigida do personagem e salva um único arquivo .rbxm para o Studio Up, com malhas, texturas, juntas e animações", ICONS.exportar)
exportButton.ClickableWhenViewportHidden = true
local animButton = toolbar:CreateButton("Preparar animações", "Guarda os quadros das animações selecionadas para o Studio Up", ICONS.animacoes)
animButton.ClickableWhenViewportHidden = true
local r6 = {"HumanoidRootPart","Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"}
local r15 = {"HumanoidRootPart","Head","UpperTorso","LowerTorso","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"}
-- Um StringValue aceita até 200 mil letras: os dados grandes vão em pedaços.
local CHUNK = 190000
-- Imagens maiores que isso são reduzidas (o Studio Up desenha no máximo 1024 px).
local MAX_IMAGE = 1024

-- ===== Animações: curvas (CurveAnimation) viram quadros a cada 1/30 s; as antigas já vêm em quadros =====
local function toKeyframes(clip)
 if clip:IsA("KeyframeSequence") then return clip:Clone() end
 local length = 0
 for _, d in ipairs(clip:GetDescendants()) do
  if d:IsA("FloatCurve") then local keys = d:GetKeys() if #keys > 0 then length = math.max(length, keys[#keys].Time) end end
 end
 local ks = Instance.new("KeyframeSequence")
 ks.Loop = clip.Loop
 ks.Priority = clip.Priority
 local frames = math.max(1, math.ceil(length * 30))
 for k = 0, frames do
  local t = math.min(length, k / 30)
  local keyframe = Instance.new("Keyframe")
  keyframe.Time = t
  local function build(folder, parentPose)
   for _, f in ipairs(folder:GetChildren()) do
    if f:IsA("Folder") then
     local pose = Instance.new("Pose")
     pose.Name = f.Name
     local pos, rot, has = Vector3.zero, CFrame.identity, false
     local pc = f:FindFirstChild("Position")
     if pc and pc:IsA("Vector3Curve") then local v = pc:GetValueAtTime(t) pos = Vector3.new(v[1] or 0, v[2] or 0, v[3] or 0) has = true end
     local rc = f:FindFirstChild("Rotation")
     if rc and rc:IsA("EulerRotationCurve") then rot = rc:GetRotationAtTime(t) has = true
     elseif rc and rc:IsA("RotationCurve") then local r = rc:GetValueAtTime(t) if r then rot = r end has = true end
     pose.CFrame = CFrame.new(pos) * rot.Rotation
     pose.Weight = has and 1 or 0
     pose.Parent = parentPose
     build(f, pose)
    end
   end
  end
  build(clip, keyframe)
  keyframe.Parent = ks
 end
 return ks
end
-- Guarda os quadros dentro de cada Animation (KeyframeSequence "LevelUpQuadros"). Devolve quantas deram certo.
local function bakeAnimations(list, refresh)
 local Clips = game:GetService("AnimationClipProvider")
 local done = 0
 for _, anim in ipairs(list) do
  local old = anim:FindFirstChild("LevelUpQuadros")
  if old and not refresh then
   done += 1
  else
   local got, clip = pcall(function() return Clips:GetAnimationClipAsync(anim.AnimationId) end)
   if got and clip then
    if old then old:Destroy() end
    local ks = toKeyframes(clip)
    ks.Name = "LevelUpQuadros"
    ks.Parent = anim
    done += 1
   else
    warn("Level Up: não foi possível ler a animação " .. anim:GetFullName() .. " (" .. anim.AnimationId .. "). Ela precisa ser sua ou do grupo do jogo.")
   end
  end
 end
 return done
end

-- ===== Malhas e imagens dentro do arquivo =====
local function store(folder, prefix, uri, data)
 local text = buffer.tostring(Encoding:Base64Encode(Encoding:CompressBuffer(data, Enum.CompressionAlgorithm.Zstd, 9)))
 local parts = math.ceil(#text / CHUNK)
 for k = 1, parts do
  local value = Instance.new("StringValue")
  value.Name = prefix .. ":" .. uri .. "#" .. k .. "/" .. parts
  value.Value = string.sub(text, (k - 1) * CHUNK + 1, k * CHUNK)
  value.Parent = folder
 end
 return #text
end
-- Malha: cada canto de triângulo com a mesma posição, UV e normal vira um vértice.
-- Formato LUM1: "LUM1", vértices, triângulos, depois 8 números por vértice (posição, normal, UV) e os índices.
local function meshBuffer(content)
 local mesh = Assets:CreateEditableMeshAsync(content)
 local ok, result = pcall(function()
  local index, verts, tris = {}, {}, {}
  local faces = mesh:GetFaces()
  for _, f in ipairs(faces) do
   local vs, us, ns = mesh:GetFaceVertices(f), mesh:GetFaceUVs(f), mesh:GetFaceNormals(f)
   if #vs == 3 then
    for c = 1, 3 do
     local key = tostring(vs[c]) .. ":" .. tostring(us[c]) .. ":" .. tostring(ns[c])
     local i = index[key]
     if not i then
      local p = mesh:GetPosition(vs[c])
      local n = ns[c] and mesh:GetNormal(ns[c]) or Vector3.zero
      local uv = us[c] and mesh:GetUV(us[c]) or Vector2.zero
      table.insert(verts, {p.X, p.Y, p.Z, n.X, n.Y, n.Z, uv.X, uv.Y, vs[c]})
      i = #verts - 1
      index[key] = i
     end
     table.insert(tris, i)
    end
   end
  end
  assert(#tris > 0, "malha vazia")
  -- Partes coladas: cada vértice pode seguir até 4 partes do corpo (ex.: o ombro segue o tronco e o braço).
  local skin, names, nameBytes = {}, {}, 0
  local okBones, bones = pcall(function() return mesh:GetBones() end)
  if okBones and #bones > 0 and #bones <= 255 then
   local slot = {}
   for i, bone in ipairs(bones) do
    local okName, name = pcall(function() return mesh:GetBoneName(bone) end)
    name = okName and tostring(name) or ("parte" .. i)
    name = string.sub(name, 1, 255)
    table.insert(names, name)
    nameBytes += 1 + #name
    slot[bone] = i - 1
   end
   local any = false
   for v, row in ipairs(verts) do
    local okB, ids = pcall(function() return mesh:GetVertexBones(row[9]) end)
    local okW, ws = pcall(function() return mesh:GetVertexBoneWeights(row[9]) end)
    local entry = {0, 0, 0, 0, 0, 0, 0, 0}
    if okB and okW and ids and ws then
     for k = 1, math.min(4, #ids) do
      local index, weight = slot[ids[k]], ws[k] or 0
      if index and weight > 0 then
       entry[k] = index
       entry[4 + k] = math.clamp(math.round(weight * 255), 0, 255)
       any = true
      end
     end
    end
    skin[v] = entry
   end
   if not any then skin, names, nameBytes = {}, {}, 0 end
  end
  local hasSkin = #names > 0
  local b = buffer.create(12 + #verts * 32 + #tris * 4 + (hasSkin and (1 + nameBytes + #verts * 8) or 0))
  buffer.writestring(b, 0, hasSkin and "LUM2" or "LUM1")
  buffer.writeu32(b, 4, #verts)
  buffer.writeu32(b, 8, #tris // 3)
  local o = 12
  for _, v in ipairs(verts) do
   for k = 1, 8 do buffer.writef32(b, o, v[k]) o += 4 end
  end
  for _, i in ipairs(tris) do buffer.writeu32(b, o, i) o += 4 end
  if hasSkin then
   buffer.writeu8(b, o, #names) o += 1
   for _, name in ipairs(names) do
    buffer.writeu8(b, o, #name) o += 1
    buffer.writestring(b, o, name) o += #name
   end
   for _, entry in ipairs(skin) do
    for k = 1, 8 do buffer.writeu8(b, o, entry[k]) o += 1 end
   end
  end
  return b
 end)
 mesh:Destroy()
 if not ok then error(result) end
 return result
end
-- Imagem: formato LUI1, "LUI1", largura, altura e os pixels RGBA.
local function imageBuffer(uri)
 local image = Assets:CreateEditableImageAsync(Content.fromUri(uri))
 local ok, result = pcall(function()
  local size = image.Size
  local pixels = image:ReadPixelsBuffer(Vector2.zero, size)
  local w, h = size.X, size.Y
  local step = 1
  while w / step > MAX_IMAGE or h / step > MAX_IMAGE do step *= 2 end
  local ow, oh = math.floor(w / step), math.floor(h / step)
  local b = buffer.create(12 + ow * oh * 4)
  buffer.writestring(b, 0, "LUI1")
  buffer.writeu32(b, 4, ow)
  buffer.writeu32(b, 8, oh)
  if step == 1 then
   buffer.copy(b, 12, pixels, 0, w * h * 4)
  else
   for y = 0, oh - 1 do
    for x = 0, ow - 1 do
     buffer.writeu32(b, 12 + (y * ow + x) * 4, buffer.readu32(pixels, ((y * step) * w + x * step) * 4))
    end
   end
  end
  return b
 end)
 image:Destroy()
 if not ok then error(result) end
 return result
end
local function contentUri(read)
 local ok, value = pcall(read)
 if not ok then return "" end
 if typeof(value) == "Content" then return value.Uri or "" end
 return tostring(value or "")
end

-- ===== Exportar personagem =====
local busy = false
local function export()
 if busy then return end
 busy = true
 local copy
 local allocated = {}
 local function keep(part) table.insert(allocated, part) return part end
 local ok, err = pcall(function()
  local selected = Selection:Get()
  assert(#selected == 1, "Selecione um personagem completo ou uma peça dele.")
  local source = selected[1]
  while source and not (source:IsA("Model") and source:FindFirstChild("HumanoidRootPart")) do source = source.Parent end
  assert(source and source ~= workspace, "Selecione um Model de personagem completo (R6/R15).")
  local required = source:FindFirstChild("UpperTorso") and r15 or r6
  local bodies, notes, count = {}, {}, 0
  -- peça original → cópia (para refazer Part0/Part1 das juntas e soldas dentro da cópia)
  local copies = {}
  local function note(text) notes[text] = (notes[text] or 0) + 1 end
  for _, name in ipairs(required) do
   local part = source:FindFirstChild(name)
   assert(part and part:IsA("BasePart"), "Falta a peça " .. name)
   bodies[name] = part
  end
  copy = Instance.new("Model")
  copy.Name = string.gsub(source.Name, "_Appearance$", "") .. "_Appearance"
  -- Fica na peça: Attachments, juntas (Motor6D e AnimationConstraint), ossos, SurfaceAppearance e Decals.
  -- Sai: scripts, gaiolas, controladores e qualquer outra coisa que execute.
  local function clean(parent)
   for _, child in ipairs(parent:GetChildren()) do
    if child:IsA("SurfaceAppearance") or child:IsA("Decal") then
     child:ClearAllChildren()
    elseif child:IsA("Bone") or child:IsA("Attachment") then clean(child)
    elseif child:IsA("Motor6D") or child:IsA("AnimationConstraint") then child:ClearAllChildren()
    else child:Destroy() end
   end
  end
  -- Peças novas (malha convertida ou bloco) não trazem os filhos: copia os Attachments, as juntas e as imagens do original.
  local function carryJoints(from, to)
   for _, child in ipairs(from:GetChildren()) do
    if child:IsA("Attachment") or child:IsA("Motor6D") or child:IsA("AnimationConstraint") or child:IsA("Decal") then
     local old = child.Archivable
     child.Archivable = true
     local made, result = pcall(function() return child:Clone() end)
     child.Archivable = old
     if made and result then result.Parent = to end
    end
   end
  end
  local function visual(part, name, parent)
   assert(count < 128, "Máximo de 128 peças visuais. Reduza os acessórios.")
   local cloned
   local fresh = false
   -- FileMesh usa o tamanho nativo da malha multiplicado por Scale, não o Size do Part.
   local special = part:FindFirstChildWhichIsA("SpecialMesh")
   if special and special.MeshType == Enum.MeshType.FileMesh and special.MeshId ~= "" then
    local made, result = pcall(function() return Assets:CreateMeshPartAsync(Content.fromUri(special.MeshId), {CollisionFidelity = Enum.CollisionFidelity.Box}) end)
    if made and result then
     cloned = keep(result)
     fresh = true
     cloned.Size = Vector3.new(math.max(0.01, cloned.Size.X * math.abs(special.Scale.X)), math.max(0.01, cloned.Size.Y * math.abs(special.Scale.Y)), math.max(0.01, cloned.Size.Z * math.abs(special.Scale.Z)))
     cloned.TextureID = special.TextureId
    else
     note("SpecialMesh sem permissão de conversão: substituído por forma simples")
    end
   end
   if not cloned then
    if part.ClassName == "Part" or part.ClassName == "MeshPart" then
     local old = part.Archivable
     part.Archivable = true
     local worked, result = pcall(function() return part:Clone() end)
     part.Archivable = old
     assert(worked and result, "Não foi possível copiar " .. part.Name)
     cloned = keep(result)
    else
     cloned = keep(Instance.new("Part"))
     fresh = true
     cloned.Size = part.Size
     note("Peça " .. part.ClassName .. ": substituída por bloco")
    end
    if special and cloned:IsA("Part") then
     if special.MeshType == Enum.MeshType.Sphere or special.MeshType == Enum.MeshType.Head then
      cloned.Shape = Enum.PartType.Ball
     elseif special.MeshType == Enum.MeshType.Cylinder then
      cloned.Shape = Enum.PartType.Cylinder
     end
     if special.MeshType ~= Enum.MeshType.FileMesh then
      cloned.Size = Vector3.new(math.max(0.01, part.Size.X * math.abs(special.Scale.X)), math.max(0.01, part.Size.Y * math.abs(special.Scale.Y)), math.max(0.01, part.Size.Z * math.abs(special.Scale.Z)))
      note("SpecialMesh primitivo: forma aproximada")
     end
    end
   end
   clean(cloned) -- sem scripts, gaiolas ou controladores executáveis
   if fresh then carryJoints(part, cloned) end
   cloned.Name = name
   cloned.CFrame = part.CFrame * CFrame.new(special and special.Offset or Vector3.zero)
   cloned.Color = part.Color
   cloned.Material = part.Material
   cloned.Transparency = part.Transparency
   cloned.Reflectance = part.Reflectance
   if special then
    local v = special.VertexColor
    cloned.Color = Color3.new(part.Color.R * v.X, part.Color.G * v.Y, part.Color.B * v.Z)
   end
   -- Só a raiz fica presa: o resto segue as juntas e soldas (como um Rig do Roblox).
   cloned.Anchored = name == "HumanoidRootPart"
   cloned.CanTouch = false
   cloned.CanQuery = false
   if name == "HumanoidRootPart" then cloned.Transparency = 1 cloned.CanCollide = false end
   count += 1
   copies[part] = cloned
   cloned.Parent = parent or copy
   return cloned
  end
  for _, name in ipairs(required) do visual(bodies[name], name) end
  local function weld(name, part0, part1)
   local w = keep(Instance.new("WeldConstraint"))
   w.Name = name
   w.Part0 = part0
   w.Part1 = part1
   w.Parent = part0
   return w
  end
  -- Acessório no formato do Roblox: Accessory → Handle (com o Attachment) soldado à peça do corpo.
  local function accessory(name, accessoryType, parts, bone)
   local acc = keep(Instance.new("Accessory"))
   acc.Name = name
   if accessoryType then pcall(function() acc.AccessoryType = accessoryType end) end
   local handle
   for _, part in ipairs(parts) do
    local isHandle = handle == nil
    local made = visual(part, isHandle and "Handle" or part.Name, acc)
    made.CanCollide = false
    if isHandle then
     handle = made
     weld("AccessoryWeld", made, copies[bodies[bone]])
    else
     weld("WeldConstraint", handle, made)
    end
   end
   acc.Parent = copy
  end
  -- A peça principal vem primeiro (o Handle); as outras ficam soldadas a ela.
  local function ordered(obj)
   local list, first = {}, obj:FindFirstChild("Handle")
   if first and first:IsA("BasePart") then table.insert(list, first) end
   for _, part in ipairs(obj:GetDescendants()) do
    if part:IsA("BasePart") and part ~= first then table.insert(list, part) end
   end
   return list
  end
  local animate
  for _, obj in ipairs(source:GetChildren()) do
   -- Cópia feita pela v5: acessórios eram peças soltas LUAccessory_<osso>_<n>. Viram Accessory de novo.
   if obj:IsA("BasePart") then
    local bone = string.match(obj.Name, "^LUAccessory_(.-)_%d+$")
    if bone and bodies[bone] and bone ~= "HumanoidRootPart" then
     accessory("Acessorio", nil, {obj}, bone)
    elseif not bone and bodies[obj.Name] ~= obj then
     -- Peça solta soldada ao corpo (por exemplo, um chapéu com WeldConstraint): vira acessório.
     local found
     local function check(joint)
      if found or not (joint:IsA("JointInstance") or joint:IsA("WeldConstraint")) then return end
      local other = joint.Part0 == obj and joint.Part1 or joint.Part1 == obj and joint.Part0
      if other and bodies[other.Name] == other and other.Name ~= "HumanoidRootPart" then found = other.Name end
     end
     for _, joint in ipairs(obj:GetDescendants()) do check(joint) end
     for _, body in pairs(bodies) do for _, joint in ipairs(body:GetChildren()) do check(joint) end end
     if found then accessory(obj.Name, nil, {obj}, found) else note("Peça solta sem solda com o corpo removida") end
    end
   end
   if obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("BodyColors") or obj:IsA("Humanoid") then
    local old = obj.Archivable
    obj.Archivable = true
    local clonedOk, cloned = pcall(function() return obj:Clone() end)
    obj.Archivable = old
    assert(clonedOk and cloned, "Não foi possível preservar " .. obj.ClassName)
    keep(cloned)
    cloned:ClearAllChildren()
    cloned.Parent = copy
   end
   if obj.Name == "Animate" and obj:IsA("BaseScript") then animate = obj end
   if obj:IsA("Accessory") or obj:IsA("Hat") then
    if obj:FindFirstChildWhichIsA("WrapLayer", true) then
     note("Roupa em camadas removida: deformação não suportada")
    else
     local handle = obj:FindFirstChild("Handle")
     local bone
     if handle and handle:IsA("BasePart") then
      -- A solda conserva o ponto real de fixação, inclusive acessórios sem Attachment.
      for _, joint in ipairs(handle:GetDescendants()) do
       if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") then
        local other = joint.Part0 == handle and joint.Part1 or joint.Part1 == handle and joint.Part0
        if other and bodies[other.Name] == other and other.Name ~= "HumanoidRootPart" then bone = other.Name break end
       end
      end
      if not bone then
       for _, att in ipairs(handle:GetChildren()) do
        if att:IsA("Attachment") then
         for _, name in ipairs(required) do
          if name ~= "HumanoidRootPart" and bodies[name]:FindFirstChild(att.Name) then bone = name break end
         end
        end
        if bone then break end
       end
      end
     end
     if bone then
      accessory(obj.Name, obj:IsA("Accessory") and obj.AccessoryType or nil, ordered(obj), bone)
     else note("Acessório sem fixação reconhecida removido") end
    end
   end
  end
  -- Juntas copiadas ainda apontam para as peças originais: passam a ligar as peças da cópia.
  for _, joint in ipairs(copy:GetDescendants()) do
   if joint:IsA("Motor6D") then
    local p0, p1 = copies[joint.Part0] or joint.Part0, copies[joint.Part1] or joint.Part1
    if p0 and p1 and p0:IsDescendantOf(copy) and p1:IsDescendantOf(copy) then
     joint.Part0 = p0
     joint.Part1 = p1
    else
     note("Junta sem as duas peças no personagem removida")
     joint:Destroy()
    end
   elseif joint:IsA("AnimationConstraint") then
    -- Junta nova do Roblox: liga dois Attachments. Passa a usar os Attachments de mesmo nome nas peças da cópia.
    -- Ao copiar a peça, o Attachment da própria peça já vem trocado pelo da cópia: esse fica como está.
    local function moved(att)
     if att and att:IsDescendantOf(copy) then return att end
     local part = att and copies[att.Parent]
     return part and part:FindFirstChild(att.Name)
    end
    local a0, a1 = moved(joint.Attachment0), moved(joint.Attachment1)
    if a0 and a1 then
     joint.Attachment0 = a0
     joint.Attachment1 = a1
    else
     note("Junta sem as duas peças no personagem removida")
     joint:Destroy()
    end
   end
  end
  for _, obj in ipairs(source:GetDescendants()) do
   if obj:IsA("ShirtGraphic") then note("ShirtGraphic removido: use Shirt para a estampa clássica")
   elseif obj:IsA("WrapTarget") then note("WrapTarget removido: gaiola desnecessária no Studio Up")
   elseif obj:IsA("FaceControls") then note("Animação facial removida: cabeça permanece estática") end
  end
  -- Animate: o do personagem ou o de StarterPlayer > StarterCharacterScripts. Só ficam as animações.
  if not animate then
   local scripts = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
   local found = scripts and scripts:FindFirstChild("Animate")
   if found and found:IsA("BaseScript") then animate = found end
  end
  local animCount, animDone = 0, 0
  if animate then
   local old = animate.Archivable
   animate.Archivable = true
   local made, cloned = pcall(function() return animate:Clone() end)
   animate.Archivable = old
   if made and cloned then
    keep(cloned)
    local list = {}
    for _, d in ipairs(cloned:GetDescendants()) do
     if d:IsA("Animation") then table.insert(list, d)
     elseif d:IsA("BaseScript") then d:Destroy() end
    end
    animCount = #list
    animDone = bakeAnimations(list, false)
    cloned.Parent = copy
   end
  else
   note("Sem script Animate: o Studio Up usa as animações padrão")
  end
  copy.PrimaryPart = copy:FindFirstChild("HumanoidRootPart")
  -- Malhas e imagens vão dentro do arquivo. As que a Roblox não deixa ler (de outra pessoa) ficam só com o ID.
  local resources = Instance.new("Folder")
  resources.Name = "LevelUpRecursos"
  local seen, meshes, images, bytes, locked = {}, 0, 0, 0, 0
  local function embed(prefix, uri, read)
   if uri == "" or seen[prefix .. uri] then return end
   seen[prefix .. uri] = true
   local got, data = pcall(read)
   if got then
    bytes += store(resources, prefix, uri, data)
    if prefix == "malha" then meshes += 1 else images += 1 end
   else
    locked += 1
   end
  end
  for _, obj in ipairs(copy:GetDescendants()) do
   if obj:IsA("MeshPart") then
    local uri = contentUri(function() return obj.MeshContent end)
    embed("malha", uri, function() return meshBuffer(obj.MeshContent) end)
    local surface = obj:FindFirstChildWhichIsA("SurfaceAppearance")
    local tex = surface and contentUri(function() return surface.ColorMapContent end) or ""
    if tex == "" and surface then tex = surface.ColorMap end
    if tex == "" then tex = contentUri(function() return obj.TextureContent end) end
    embed("imagem", tex, function() return imageBuffer(tex) end)
   elseif obj:IsA("Decal") then
    local tex = contentUri(function() return obj.TextureContent end)
    embed("imagem", tex, function() return imageBuffer(tex) end)
   end
   if bytes > 30 * 1024 * 1024 then error("O personagem passa de 30 MB. Reduza os acessórios ou as imagens.") end
  end
  resources.Parent = copy
  History:SetWaypoint("Antes de exportar personagem Level Up")
  copy.Parent = workspace
  Selection:Set({copy})
  History:SetWaypoint("Personagem Level Up exportado")
  print("Level Up " .. VERSION .. ": cópia pronta com " .. count .. " peças, juntas, Attachments, acessórios e " .. animDone .. " de " .. animCount .. " animações.")
  print("Level Up: " .. meshes .. " malhas e " .. images .. " imagens guardadas no arquivo (" .. math.ceil(bytes / 1024) .. " KB).")
  if locked > 0 then warn("Level Up: " .. locked .. " malha(s)/imagem(ns) de outra pessoa não puderam ser lidas; o Studio Up baixa pelo ID quando houver internet.") end
  for message, total in pairs(notes) do warn("Level Up: " .. message .. " (" .. total .. "). Original preservado.") end
  local saved = plugin:PromptSaveSelectionAsync(copy.Name .. ".rbxm")
  -- Os dados guardados só servem para o arquivo: a cópia no jogo fica leve.
  resources:Destroy()
  if saved then
   print("Level Up: pronto! No Studio Up, clique em Importar personagem e escolha só este arquivo .rbxm.")
  else
   warn("Level Up: o arquivo não foi salvo. Clique em Exportar personagem de novo.")
  end
 end)
 if not ok then
  for _, part in ipairs(allocated) do pcall(function() part:Destroy() end) end
  if copy then copy:Destroy() end
  warn("Level Up: " .. tostring(err))
 end
 busy = false
end
exportButton.Click:Connect(export)

-- ===== Preparar animações =====
-- Animações da Roblox (rbxassetid) não podem ser baixadas pelo Studio Up. Este botão guarda os quadros
-- dentro de cada Animation selecionada (ou dentro dos objetos selecionados, como o script Animate).
-- Útil para animações do jogo inteiro (.rbxlx); o Exportar personagem já faz isso com o Animate.
local animBusy = false
animButton.Click:Connect(function()
 if animBusy then return end
 animBusy = true
 local ok, err = pcall(function()
  local list = {}
  for _, obj in ipairs(Selection:Get()) do
   if obj:IsA("Animation") then table.insert(list, obj) end
   for _, d in ipairs(obj:GetDescendants()) do if d:IsA("Animation") then table.insert(list, d) end end
  end
  assert(#list > 0, "Selecione as Animations ou o objeto que as guarda (por exemplo, o script Animate).")
  History:SetWaypoint("Antes de preparar animações Level Up")
  local done = bakeAnimations(list, true)
  History:SetWaypoint("Animações Level Up preparadas")
  print("Level Up " .. VERSION .. ": " .. done .. " de " .. #list .. " animações preparadas. Salve o jogo em .rbxlx e importe no Studio Up.")
 end)
 if not ok then warn("Level Up: " .. tostring(err)) end
 animBusy = false
end)
