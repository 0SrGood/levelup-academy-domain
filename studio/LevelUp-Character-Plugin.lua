-- Level Up: exportador de Rigs R6/R15 v6 para o Studio Up.
-- Cria uma cópia; nunca remove componentes do personagem original.
-- v6: a cópia mantém a estrutura real do Roblox. Juntas Motor6D, Attachments e cada
-- acessório como Accessory com Handle, soldado ao corpo por uma AccessoryWeld.
-- Assim o Rig anima e troca acessórios no Studio Up como no Roblox.
-- Salve a cópia em .rbxmx/.rbxm. Texturas/malhas precisam de acesso no navegador.
local Selection = game:GetService("Selection")
local History = game:GetService("ChangeHistoryService")
local Assets = game:GetService("AssetService")
local VERSION = "v6"
local toolbar = plugin:CreateToolbar("Level Up")
local button = toolbar:CreateButton("Preparar personagem", "Prepara uma cópia R6/R15 com juntas, Attachments e acessórios para o Studio Up", "rbxasset://textures/StudioToolbox/AssetPreview/more.png")
button.ClickableWhenViewportHidden = true
local r6 = {"HumanoidRootPart","Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"}
local r15 = {"HumanoidRootPart","Head","UpperTorso","LowerTorso","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"}
local exportButton = toolbar:CreateButton("Exportar personagem local", "Exporta OBJ e identificação RBXM para importar o Rig no Studio Up", "rbxasset://textures/StudioToolbox/AssetPreview/more.png")
exportButton.ClickableWhenViewportHidden = true
local busy = false
local function prepare(exportLocal)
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
  -- nomes únicos usados só durante a exportação (o OBJ e o RBXM precisam dos mesmos nomes)
  local exportNames = {}
  local function note(text) notes[text] = (notes[text] or 0) + 1 end
  for _, name in ipairs(required) do
   local part = source:FindFirstChild(name)
   assert(part and part:IsA("BasePart"), "Falta a peça " .. name)
   bodies[name] = part
  end
  copy = Instance.new("Model")
  copy.Name = string.gsub(source.Name, "_Appearance$", "") .. "_Appearance"
  -- Fica na cópia: Attachments (pontos de encaixe), Motor6D e AnimationConstraint (juntas que animam) e ossos.
  -- Sai: scripts, gaiolas, controladores e qualquer outra coisa que execute.
  local function clean(parent)
   for _, child in ipairs(parent:GetChildren()) do
    if child:IsA("SurfaceAppearance") then
     child:ClearAllChildren()
    elseif child:IsA("Bone") or child:IsA("Attachment") then clean(child)
    elseif child:IsA("Motor6D") or child:IsA("AnimationConstraint") then child:ClearAllChildren()
    else child:Destroy() end
   end
  end
  -- Peças novas (malha convertida ou bloco) não trazem os filhos: copia os Attachments e as juntas do original.
  local function carryJoints(from, to)
   for _, child in ipairs(from:GetChildren()) do
    if child:IsA("Attachment") or child:IsA("Motor6D") or child:IsA("AnimationConstraint") then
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
   local surface = part:FindFirstChildWhichIsA("SurfaceAppearance")
   if surface and cloned:IsA("MeshPart") then
    note("SurfaceAppearance preservado; o Studio Up usa a cor principal e a transparência")
   end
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
   assert(count <= 128, "Máximo de 128 peças visuais. Reduza os acessórios.")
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
  local accessoryIndex = 0
  -- Acessório no formato do Roblox: Accessory → Handle (com o Attachment) soldado à peça do corpo.
  local function accessory(name, accessoryType, parts, bone)
   local acc = keep(Instance.new("Accessory"))
   acc.Name = name
   if accessoryType then pcall(function() acc.AccessoryType = accessoryType end) end
   local handle
   for _, part in ipairs(parts) do
    accessoryIndex += 1
    local exportName = "LUAccessory_" .. bone .. "_" .. accessoryIndex
    local isHandle = handle == nil
    local made = visual(part, exportLocal and exportName or (isHandle and "Handle" or part.Name), acc)
    made.CanCollide = false
    table.insert(exportNames, {part = made, final = isHandle and "Handle" or part.Name, export = exportName})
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
  for _, obj in ipairs(source:GetChildren()) do
   -- Cópia feita pela v5: acessórios eram peças soltas LUAccessory_<osso>_<n>. Viram Accessory de novo.
   if obj:IsA("BasePart") then
    local bone = string.match(obj.Name, "^LUAccessory_(.-)_%d+$")
    if bone and bodies[bone] and bone ~= "HumanoidRootPart" then
     accessory("Acessorio", nil, {obj}, bone)
    end
   end
   -- Humanoid conserva a composição das roupas na prévia do próprio Roblox Studio.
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
    local function moved(att)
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
   elseif obj:IsA("Decal") or obj:IsA("Texture") then note("Decal/Texture removido: a imagem vai na textura do OBJ")
   elseif obj:IsA("WrapTarget") then note("WrapTarget removido: gaiola desnecessária no Studio Up")
   elseif obj:IsA("FaceControls") then note("Animação facial removida: cabeça permanece estática") end
  end
  copy.PrimaryPart = copy:FindFirstChild("HumanoidRootPart")
  History:SetWaypoint("Antes de preparar personagem Level Up")
  copy.Parent = workspace
  Selection:Set({copy})
  History:SetWaypoint("Personagem Level Up preparado")
  print("Level Up " .. VERSION .. ": cópia pronta com " .. count .. " peças, juntas Motor6D, Attachments e acessórios (Accessory + Handle).")
  for message, total in pairs(notes) do warn("Level Up: " .. message .. " (" .. total .. "). Original preservado.") end
  print("Level Up: malhas e texturas privadas ainda dependem das permissões da Roblox; não são desbloqueadas pelo plugin.")
  if exportLocal then
   print("Level Up: etapa 1/2 — salve o OBJ e mantenha o MTL e todas as imagens geradas.")
   PluginManager():ExportSelection(copy.Name .. ".obj")
   Selection:Set({copy})
   print("Level Up: etapa 2/2 — salve também o RBXM de identificação. Ele guarda as juntas e os acessórios do Rig.")
   local saved = plugin:PromptSaveSelectionAsync(copy.Name .. "_identificacao.rbxm")
   -- Os nomes únicos só servem para o OBJ e o RBXM; a cópia no Roblox volta a ter Handle.
   for _, item in ipairs(exportNames) do item.part.Name = item.final end
   if saved then
    print("Level Up: agora selecione juntos no Studio Up o OBJ, MTL, todas as imagens e este RBXM. O Rig chega com juntas e acessórios.")
   else
    warn("Level Up: identificação não foi salva. Exporte novamente e conclua as duas etapas para montar o Rig.")
   end
  end
 end)
 if not ok then
  for _, part in ipairs(allocated) do part:Destroy() end
  if copy then copy:Destroy() end
  warn("Level Up: " .. tostring(err))
 end
 busy = false
end
button.Click:Connect(function() prepare(false) end)
exportButton.Click:Connect(function() prepare(true) end)
-- Animações da Roblox (rbxassetid) não podem ser baixadas pelo Studio Up. Este botão guarda os quadros
-- dentro de cada Animation selecionada (ou dentro dos objetos selecionados, como o script Animate):
-- uma KeyframeSequence filha da Animation. Salve o jogo em .rbxlx e importe no Studio Up.
local animButton = toolbar:CreateButton("Preparar animações", "Guarda os quadros das animações selecionadas para o Studio Up", "rbxasset://textures/StudioToolbox/AssetPreview/more.png")
animButton.ClickableWhenViewportHidden = true
-- Animação nova (CurveAnimation, feita de curvas) vira quadros a cada 1/30 s; a antiga já vem em quadros.
local function toKeyframes(clip)
 if clip:IsA("KeyframeSequence") then return clip end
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
local animBusy = false
animButton.Click:Connect(function()
 if animBusy then return end
 animBusy = true
 local ok, err = pcall(function()
  local Clips = game:GetService("AnimationClipProvider")
  local list = {}
  for _, obj in ipairs(Selection:Get()) do
   if obj:IsA("Animation") then table.insert(list, obj) end
   for _, d in ipairs(obj:GetDescendants()) do if d:IsA("Animation") then table.insert(list, d) end end
  end
  assert(#list > 0, "Selecione as Animations ou o objeto que as guarda (por exemplo, o script Animate).")
  History:SetWaypoint("Antes de preparar animações Level Up")
  local done = 0
  for _, anim in ipairs(list) do
   local got, clip = pcall(function() return Clips:GetAnimationClipAsync(anim.AnimationId) end)
   if got and clip then
    local old = anim:FindFirstChild("LevelUpQuadros")
    if old then old:Destroy() end
    local ks = toKeyframes(clip)
    ks.Name = "LevelUpQuadros"
    ks.Parent = anim
    done += 1
   else
    warn("Level Up: não foi possível ler a animação " .. anim:GetFullName() .. " (" .. anim.AnimationId .. "). Ela precisa ser sua ou do grupo do jogo.")
   end
  end
  History:SetWaypoint("Animações Level Up preparadas")
  print("Level Up " .. VERSION .. ": " .. done .. " de " .. #list .. " animações preparadas. Salve o jogo em .rbxlx e importe no Studio Up.")
 end)
 if not ok then warn("Level Up: " .. tostring(err)) end
 animBusy = false
end)
