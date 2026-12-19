--[[
    ═══════════════════════════════════════════════════════════
    💜 HUB DE CASAL - V7.4 (FLORES 3D REAIS + BALÃO) 💜
    ═══════════════════════════════════════════════════════════
    - Rosa (Sakura) 3D: Mesh 17640172681
    - Tulipa 3D: Mesh 17640172661
    - Balão de Coração bônus: Mesh 146063878
    - Headsit instantâneo + gravidade 0
    - Abraço com puxão FE R6 Hug
    ═══════════════════════════════════════════════════════════
]]

-- ═══════════════════════════════════════════════════════════
-- ⚙️ CONFIGURAÇÕES FIXAS
-- ═══════════════════════════════════════════════════════════
local MODO_DEBUG = true
local BIN_ID = "6b25e03026847e55ce63adf4"
local API_KEY = "$2a$10$bq9SGXhVn3K/Ca8oarJXLups4zRcPNmVSH2cvIuUxfpZEVWhYPAj2"

local ID_IMAGEM_FUNDO = "rbxassetid://139790807158370"

local USUARIOS = {
    galeraejr2 = { parceiro = "Luis_Alb22", titulo = "Ultron ❤",        apelido = "Ultron" },
    Luis_Alb22 = { parceiro = "galeraejr2", titulo = "Par de Teste 💜", apelido = "Luis"   },
}

local DISTANCIA_ABRACO = 6
local DISTANCIA_HEADSIT = 6
local TEMPO_ESPERA_ABRACO = 2
local TEMPO_ABRACO_DURACAO = 5

-- ⭐ IDs de animação
local ID_ANIM_HEADSIT = "rbxassetid://123524329968844"
local ID_ANIM_ESPERA_ABRACO = "rbxassetid://95329785491301"
local ID_ANIM_ESPERA_FALLBACK = "rbxassetid://507770239"
local ABRACO_IDS = {
    "rbxassetid://283545583",
    "rbxassetid://225975820",
}

-- 🌸 IDs 3D das flores (extraídos do inventário)
local MESH_ROSA = "rbxassetid://17640172681"
local TEXTURE_ROSA = "rbxassetid://17640172677"
local COLORMAP_ROSA = "rbxassetid://17640198315"

local MESH_TULIPA = "rbxassetid://17640172661"
local TEXTURE_TULIPA = "rbxassetid://17640172677"
local COLORMAP_TULIPA = "rbxassetid://17640198315"

-- 🎈 Balão de Coração bônus
local MESH_BALAO = "rbxassetid://146063878"
local TEXTURE_BALAO = "rbxassetid://146063910"

-- 🌸 Configurações das flores caindo
local RAIO_MIN_FLOR = 5
local RAIO_MAX_FLOR = 8
local TEMPO_QUEDA_FLOR = 4
local TAMANHO_FLOR = 0.6
local DISTANCIA_SUMIR_FLOR = 40
local MIN_FLORES_POR_VEZ = 2
local MAX_FLORES_POR_VEZ = 5
local INTERVALO_SPAWN_FLOR = 1.5

local POLLING_LENTO = 15
local POLLING_NORMAL = 3
local POLLING_RAPIDO = 1

-- ═══════════════════════════════════════════════════════════
-- SERVIÇOS
-- ═══════════════════════════════════════════════════════════
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

local function debugPrint(...)
    if MODO_DEBUG then print("[DEBUG]", ...) end
end

local function agoraMs()
    return os.time() * 1000 + math.floor((os.clock() % 1) * 1000)
end

-- ═══════════════════════════════════════════════════════════
-- AUTO-DETECÇÃO
-- ═══════════════════════════════════════════════════════════
local MEU_PERFIL = USUARIOS[LocalPlayer.Name]
local NICK_PAR = MEU_PERFIL and MEU_PERFIL.parceiro or nil
local TEXTO_NO_MEU_AVATAR = MEU_PERFIL and MEU_PERFIL.titulo or "Parceiro ❤"
local TEXTO_NO_AVATAR_PAR = (NICK_PAR and USUARIOS[NICK_PAR] and USUARIOS[NICK_PAR].titulo) or "Parceiro 💜"

local function souDoCasal() return MEU_PERFIL ~= nil end

local function encontrarPar()
    if not NICK_PAR then return nil end
    return Players:FindFirstChild(NICK_PAR)
end

-- ═══════════════════════════════════════════════════════════
-- HTTP + JSONBIN
-- ═══════════════════════════════════════════════════════════
local function httpGet(url, headers)
    local ok, res = pcall(function()
        return request({ Url = url, Method = "GET", Headers = headers or {} })
    end)
    if ok and res then return res.StatusCode, res.Body end
    return nil, nil
end

local function httpPut(url, body, headers)
    local ok, res = pcall(function()
        return request({ Url = url, Method = "PUT", Headers = headers or {}, Body = body })
    end)
    if ok and res then return res.StatusCode, res.Body end
    return nil, nil
end

local JSONBIN_URL = "https://api.jsonbin.io/v3/b/" .. BIN_ID

local function lerEstadoRemoto()
    local status, body = httpGet(JSONBIN_URL .. "/latest", {
        ["X-Access-Key"] = API_KEY,
        ["X-Bin-Meta"] = "false"
    })
    if status == 200 and body then
        local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
        if ok and data then return data end
    end
    return nil
end

local function escreverEstadoRemoto(novoEstado)
    local json = HttpService:JSONEncode(novoEstado)
    local status = httpPut(JSONBIN_URL, json, {
        ["X-Access-Key"] = API_KEY,
        ["Content-Type"] = "application/json"
    })
    return status == 200
end

local ULTIMA_ATIVIDADE = 0
local function marcarAtividade() ULTIMA_ATIVIDADE = os.time() end

local function enviarComando(acao, dadosExtras)
    marcarAtividade()
    local estado = lerEstadoRemoto() or { ultimoComando = "", timestamp = 0, remetente = "", chat = {} }
    estado.ultimoComando = acao
    estado.dados = dadosExtras or {}
    estado.timestamp = agoraMs()
    estado.remetente = LocalPlayer.Name
    if not estado.chat then estado.chat = {} end
    return escreverEstadoRemoto(estado)
end

local function enviarMensagemPrivada(texto)
    marcarAtividade()
    local estado = lerEstadoRemoto() or { ultimoComando = "", timestamp = 0, remetente = "", chat = {} }
    if not estado.chat then estado.chat = {} end
    table.insert(estado.chat, { de = LocalPlayer.Name, texto = texto, ts = agoraMs() })
    if #estado.chat > 50 then table.remove(estado.chat, 1) end
    estado.remetente = LocalPlayer.Name
    estado.timestamp = agoraMs()
    escreverEstadoRemoto(estado)
end

-- ═══════════════════════════════════════════════════════════
-- HUD
-- ═══════════════════════════════════════════════════════════
local HUD_GUI = nil
local function garantirHUD()
    if HUD_GUI and HUD_GUI.Parent then return HUD_GUI end
    HUD_GUI = Instance.new("ScreenGui")
    HUD_GUI.Name = "CasalHUD"
    HUD_GUI.ResetOnSpawn = false
    HUD_GUI.IgnoreGuiInset = true
    HUD_GUI.DisplayOrder = 1000
    HUD_GUI.Parent = CoreGui
    return HUD_GUI
end

local function mostrarHUD(texto, duracao, cor)
    duracao = duracao or 3
    cor = cor or Color3.fromRGB(255, 100, 200)
    local gui = garantirHUD()
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 340, 0, 60)
    frame.Position = UDim2.new(0.5, -170, 0.08, 0)
    frame.BackgroundColor3 = Color3.fromRGB(40, 10, 55)
    frame.BackgroundTransparency = 0.1
    frame.BorderSizePixel = 0
    frame.Parent = gui
    local canto = Instance.new("UICorner", frame); canto.CornerRadius = UDim.new(0, 12)
    local stroke = Instance.new("UIStroke", frame); stroke.Color = cor; stroke.Thickness = 2
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = texto
    label.TextColor3 = Color3.fromRGB(255, 220, 240)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 18
    label.TextWrapped = true
    label.Parent = frame
    frame.Position = UDim2.new(0.5, -170, 0.04, 0)
    frame.BackgroundTransparency = 1
    TweenService:Create(frame, TweenInfo.new(0.4), {
        Position = UDim2.new(0.5, -170, 0.08, 0),
        BackgroundTransparency = 0.1
    }):Play()
    task.delay(duracao, function()
        if frame and frame.Parent then
            TweenService:Create(frame, TweenInfo.new(0.4), {
                Position = UDim2.new(0.5, -170, 0.04, 0),
                BackgroundTransparency = 1
            }):Play()
            task.wait(0.5)
            if frame and frame.Parent then frame:Destroy() end
        end
    end)
end

-- ═══════════════════════════════════════════════════════════
-- ESP
-- ═══════════════════════════════════════════════════════════
local function criarHighlight(alvo)
    if not alvo or not alvo.Character then return end
    local antigo = alvo.Character:FindFirstChild("CasalHighlight")
    if antigo then antigo:Destroy() end
    local h = Instance.new("Highlight")
    h.Name = "CasalHighlight"
    h.Adornee = alvo.Character
    h.FillColor = Color3.fromRGB(255, 100, 200)
    h.FillTransparency = 0.7
    h.OutlineColor = Color3.fromRGB(200, 100, 255)
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = alvo.Character
end

local function criarBillboard(alvo, texto)
    if not alvo or not alvo.Character then return end
    local head = alvo.Character:FindFirstChild("Head")
    if not head then return end
    local antigo = head:FindFirstChild("CasalBillboard")
    if antigo then antigo:Destroy() end
    local bb = Instance.new("BillboardGui")
    bb.Name = "CasalBillboard"
    bb.Adornee = head
    bb.Size = UDim2.new(0, 200, 0, 50)
    bb.StudsOffset = Vector3.new(0, 2.5, 0)
    bb.AlwaysOnTop = true
    bb.Parent = head
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = texto
    label.TextColor3 = Color3.fromRGB(255, 180, 220)
    label.TextStrokeTransparency = 0.3
    label.TextStrokeColor3 = Color3.fromRGB(80, 0, 60)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 22
    label.TextWrapped = true
    label.Parent = bb
end

-- ═══════════════════════════════════════════════════════════
-- 🌸 FLORES 3D CAINDO (MeshParts reais)
-- ═══════════════════════════════════════════════════════════
local FLOR_EQUIPADA = nil
local FLOR_LOOP_ATIVO = false
local FLORES_NO_CHAO = {}

local function criarFlor3D(tipo, posicao, alturaQueda)
    local meshId, textureId, colorMapId

    if tipo == "sakura" then
        meshId = MESH_ROSA
        textureId = TEXTURE_ROSA
        colorMapId = COLORMAP_ROSA
    else
        meshId = MESH_TULIPA
        textureId = TEXTURE_TULIPA
        colorMapId = COLORMAP_TULIPA
    end

    local parte = Instance.new("MeshPart")
    parte.Name = "CasalFlor_" .. tipo
    parte.MeshId = meshId
    parte.TextureID = textureId
    parte.Size = Vector3.new(TAMANHO_FLOR, TAMANHO_FLOR, TAMANHO_FLOR)
    parte.Anchored = true
    parte.CanCollide = false
    parte.Material = Enum.Material.SmoothPlastic
    parte.CFrame = CFrame.new(posicao + Vector3.new(0, alturaQueda or 30, 0))
    parte.Parent = Workspace

    -- SurfaceAppearance (se quiser ColorMap/NormalMap)
    local sa = Instance.new("SurfaceAppearance")
    sa.ColorMap = colorMapId
    sa.Parent = parte

    -- Tween de queda
    local alvoPos = posicao + Vector3.new(0, TAMANHO_FLOR/2, 0)
    local tweenInfo = TweenInfo.new(TEMPO_QUEDA_FLOR, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    local tween = TweenService:Create(parte, tweenInfo, { CFrame = CFrame.new(alvoPos) })
    tween:Play()

    table.insert(FLORES_NO_CHAO, parte)
    return parte
end

local function spawnarFloresEmVolta(alvo, tipo)
    if not alvo or not alvo.Character then return end
    local hrp = alvo.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local qtd = math.random(MIN_FLORES_POR_VEZ, MAX_FLORES_POR_VEZ)
    for i = 1, qtd do
        local angulo = math.random() * math.pi * 2
        local raio = math.random(RAIO_MIN_FLOR * 10, RAIO_MAX_FLOR * 10) / 10
        local offset = Vector3.new(math.cos(angulo) * raio, 0, math.sin(angulo) * raio)
        local posicao = hrp.Position + offset

        local rayOrigin = posicao + Vector3.new(0, 10, 0)
        local rayDir = Vector3.new(0, -50, 0)
        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        rayParams.FilterDescendantsInstances = { alvo.Character }
        local result = Workspace:Raycast(rayOrigin, rayDir, rayParams)
        if result then
            posicao = result.Position
        end

        task.spawn(function()
            criarFlor3D(tipo, posicao, 30 + math.random(0, 10))
        end)

        task.wait(0.2)
    end
end

local function iniciarSpawnFlores(tipo)
    if FLOR_LOOP_ATIVO then return end
    FLOR_LOOP_ATIVO = true

    task.spawn(function()
        while FLOR_LOOP_ATIVO do
            local par = encontrarPar()
            spawnarFloresEmVolta(LocalPlayer, tipo)
            if par then
                spawnarFloresEmVolta(par, tipo)
            end
            task.wait(INTERVALO_SPAWN_FLOR)
        end
    end)
end

local function pararSpawnFlores()
    FLOR_LOOP_ATIVO = false
    FLOR_EQUIPADA = nil
end

task.spawn(function()
    while true do
        task.wait(2)
        local jogadores = { LocalPlayer }
        local par = encontrarPar()
        if par then table.insert(jogadores, par) end

        for i = #FLORES_NO_CHAO, 1, -1 do
            local flor = FLORES_NO_CHAO[i]
            if not flor or not flor.Parent then
                table.remove(FLORES_NO_CHAO, i)
            else
                local distMin = math.huge
                for _, jog in ipairs(jogadores) do
                    if jog.Character and jog.Character:FindFirstChild("HumanoidRootPart") then
                        local d = (flor.Position - jog.Character.HumanoidRootPart.Position).Magnitude
                        if d < distMin then distMin = d end
                    end
                end
                if distMin > DISTANCIA_SUMIR_FLOR then
                    flor:Destroy()
                    table.remove(FLORES_NO_CHAO, i)
                end
            end
        end
    end
end)

-- ═══════════════════════════════════════════════════════════
-- 🎈 BALÃO DE CORAÇÃO BÔNUS (flutua do lado do avatar)
-- ═══════════════════════════════════════════════════════════
local BALAO_ATIVO = false

local function criarBalaoNoAvatar(alvo)
    if not alvo or not alvo.Character then return end
    local hrp = alvo.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    -- Remove balão anterior se existir
    local antigo = hrp:FindFirstChild("CasalBalao")
    if antigo then antigo:Destroy() end

    local balao = Instance.new("Part")
    balao.Name = "CasalBalao"
    balao.Size = Vector3.new(1, 1, 1)
    balao.Anchored = true
    balao.CanCollide = false
    balao.Transparency = 0
    balao.Material = Enum.Material.SmoothPlastic
    balao.CFrame = hrp.CFrame * CFrame.new(2, 2, 0)
    balao.Parent = alvo.Character

    local mesh = Instance.new("SpecialMesh")
    mesh.MeshId = MESH_BALAO
    mesh.TextureId = TEXTURE_BALAO
    mesh.Scale = Vector3.new(1, 1, 1)
    mesh.Parent = balao

    -- Flutua do lado do avatar
    task.spawn(function()
        while balao.Parent and BALAO_ATIVO do
            local r = alvo.Character and alvo.Character:FindFirstChild("HumanoidRootPart")
            if r then
                local t = tick()
                local offset = Vector3.new(2, 2 + math.sin(t * 2) * 0.3, 0)
                balao.CFrame = r.CFrame * CFrame.new(offset)
            else
                break
            end
            RunService.Heartbeat:Wait()
        end
    end)
end

local function iniciarBalao()
    BALAO_ATIVO = true
    local par = encontrarPar()
    criarBalaoNoAvatar(LocalPlayer)
    if par then criarBalaoNoAvatar(par) end
end

local function pararBalao()
    BALAO_ATIVO = false
    local antigo = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("CasalBalao")
    if antigo then antigo:Destroy() end
    local par = encontrarPar()
    if par and par.Character then
        local a = par.Character:FindFirstChild("CasalBalao")
        if a then a:Destroy() end
    end
end

-- ═══════════════════════════════════════════════════════════
-- 🌸 TOOLS NO BACKPACK (Sakura, Tulipa, Balão)
-- ═══════════════════════════════════════════════════════════
local function criarToolFlor(tipo, nome)
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local char = LocalPlayer.Character

    if backpack then
        local antiga = backpack:FindFirstChild(nome)
        if antiga then antiga:Destroy() end
    end
    if char then
        local antiga = char:FindFirstChild(nome)
        if antiga then antiga:Destroy() end
    end

    local tool = Instance.new("Tool")
    tool.Name = nome
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.ToolTip = "Equipar " .. nome

    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(0.1, 0.1, 0.1)
    handle.Transparency = 1
    handle.CanCollide = false
    handle.Anchored = false
    handle.Massless = true
    handle.Parent = tool

    tool.Equipped:Connect(function()
        FLOR_EQUIPADA = tipo
        iniciarSpawnFlores(tipo)
        mostrarHUD("🌸 Flores de " .. nome .. " ativadas!", 2)
        enviarComando("flor_on_" .. tipo)
    end)

    tool.Unequipped:Connect(function()
        pararSpawnFlores()
        mostrarHUD("Flor desequipada", 2)
        enviarComando("flor_off")
    end)

    if backpack then
        tool.Parent = backpack
    elseif char then
        tool.Parent = char
    end
end

local function criarToolBalao()
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local char = LocalPlayer.Character

    if backpack then
        local antiga = backpack:FindFirstChild("Balao")
        if antiga then antiga:Destroy() end
    end
    if char then
        local antiga = char:FindFirstChild("Balao")
        if antiga then antiga:Destroy() end
    end

    local tool = Instance.new("Tool")
    tool.Name = "Balao"
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.ToolTip = "Equipar Balao de Coração"

    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(0.1, 0.1, 0.1)
    handle.Transparency = 1
    handle.CanCollide = false
    handle.Anchored = false
    handle.Massless = true
    handle.Parent = tool

    tool.Equipped:Connect(function()
        iniciarBalao()
        mostrarHUD("🎈 Balão ativado!", 2)
    end)

    tool.Unequipped:Connect(function()
        pararBalao()
    end)

    if backpack then
        tool.Parent = backpack
    elseif char then
        tool.Parent = char
    end
end

local function criarTodasAsTools()
    criarToolFlor("sakura", "Sakura")
    criarToolFlor("tulipa", "Tulipa")
    criarToolBalao()
end

-- ═══════════════════════════════════════════════════════════
-- ABRAÇO
-- ═══════════════════════════════════════════════════════════
local ABRACO_LOOP = false
local ABRACO_EM_ESPERA = false
local ABRACO_ATIVO = false
local HUG_LOOP_ATIVO = false
local LOCKED_TARGET = nil

local function distanciaEntre(a, b)
    if not a or not b then return math.huge end
    local c1, c2 = a.Character, b.Character
    if not c1 or not c2 then return math.huge end
    local r1 = c1:FindFirstChild("HumanoidRootPart")
    local r2 = c2:FindFirstChild("HumanoidRootPart")
    if not r1 or not r2 then return math.huge end
    return (r1.Position - r2.Position).Magnitude
end

local function parEstaNaFrente()
    local par = encontrarPar()
    if not par or not LocalPlayer.Character or not par.Character then return false end
    local hrpMeu = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local hrpPar = par.Character:FindFirstChild("HumanoidRootPart")
    if not hrpMeu or not hrpPar then return false end
    return hrpMeu.CFrame.LookVector:Dot((hrpPar.Position - hrpMeu.Position).Unit) > 0.3
end

local function tocarAnimacao(alvo, ids)
    alvo = alvo or LocalPlayer
    ids = ids or ABRACO_IDS
    local char = alvo.Character
    if not char then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
    for _, id in ipairs(ids) do
        pcall(function()
            local anim = Instance.new("Animation")
            anim.AnimationId = id
            local track = animator:LoadAnimation(anim)
            track.Looped = true
            track:Play()
        end)
    end
end

local function pararAnimacoes(alvo)
    alvo = alvo or LocalPlayer
    local char = alvo.Character
    if not char then return end
    local h = char:FindFirstChildOfClass("Humanoid")
    if h then
        local a = h:FindFirstChildOfClass("Animator")
        if a then
            for _, t in ipairs(a:GetPlayingAnimationTracks()) do
                pcall(function() t:Stop() end)
            end
        end
    end
end

local function puxarParaFrenteDoPar()
    local targetPlayer = LOCKED_TARGET
    if not targetPlayer or not targetPlayer.Character then return end
    local targetRoot = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
    local meuRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not targetRoot or not meuRoot then return end
    local hugDistance = 1
    local targetCFrame = targetRoot.CFrame
    meuRoot.CFrame = CFrame.new(
        targetCFrame.Position + targetCFrame.LookVector * hugDistance,
        targetCFrame.Position
    )
end

local function iniciarHugLoop()
    if HUG_LOOP_ATIVO then return end
    HUG_LOOP_ATIVO = true
    task.spawn(function()
        while HUG_LOOP_ATIVO do
            if ABRACO_ATIVO or ABRACO_LOOP then
                puxarParaFrenteDoPar()
            end
            RunService.Heartbeat:Wait()
        end
    end)
end

local function pararHugLoop()
    HUG_LOOP_ATIVO = false
end

local function parChegouPerto()
    local par = LOCKED_TARGET or encontrarPar()
    if not par or not par.Character then return false end
    local dist = distanciaEntre(LocalPlayer, par)
    if dist > DISTANCIA_ABRACO then return false end
    if not parEstaNaFrente() then return false end
    return true
end

local function iniciarFaseAbraco(par, duracao)
    ABRACO_EM_ESPERA = false
    ABRACO_ATIVO = true
    LOCKED_TARGET = par
    tocarAnimacao(LocalPlayer, ABRACO_IDS)
    tocarAnimacao(par, ABRACO_IDS)
    iniciarHugLoop()
    mostrarHUD("Abraço iniciado! 💜", 2)

    if duracao then
        task.delay(duracao, function()
            ABRACO_ATIVO = false
            pararHugLoop()
            pararAnimacoes(LocalPlayer)
            pararAnimacoes(par)
            LOCKED_TARGET = nil
            mostrarHUD("Abraço finalizado", 2)
        end)
    end
end

local function tocarPoseEspera()
    tocarAnimacao(LocalPlayer, {ID_ANIM_ESPERA_ABRACO})
    task.delay(0.5, function()
        local char = LocalPlayer.Character
        if not char then return end
        local h = char:FindFirstChildOfClass("Humanoid")
        if not h then return end
        local a = h:FindFirstChildOfClass("Animator")
        if not a then return end
        local temAnim = false
        for _, t in ipairs(a:GetPlayingAnimationTracks()) do
            if t.Animation and t.Animation.AnimationId:find("95329785491301") then
                temAnim = true
                break
            end
        end
        if not temAnim then
            debugPrint("Pose 953... falhou, usando fallback")
            tocarAnimacao(LocalPlayer, {ID_ANIM_ESPERA_FALLBACK})
        end
    end)
end

local function iniciarAbracoNormal()
    if ABRACO_ATIVO or ABRACO_EM_ESPERA then return end
    ABRACO_EM_ESPERA = true
    LOCKED_TARGET = encontrarPar()
    tocarPoseEspera()
    mostrarHUD("Braços abertos! Esperando o par... (2s)", TEMPO_ESPERA_ABRACO, Color3.fromRGB(255, 200, 100))

    local tempoInicio = os.clock()
    task.spawn(function()
        local chegou = false
        while ABRACO_EM_ESPERA and (os.clock() - tempoInicio) < TEMPO_ESPERA_ABRACO do
            if parChegouPerto() then
                chegou = true
                break
            end
            task.wait(0.1)
        end
        if not ABRACO_EM_ESPERA then return end
        if chegou then
            local par = LOCKED_TARGET or encontrarPar()
            iniciarFaseAbraco(par, TEMPO_ABRACO_DURACAO)
        else
            ABRACO_EM_ESPERA = false
            pararAnimacoes(LocalPlayer)
            LOCKED_TARGET = nil
            mostrarHUD("O par não chegou perto a tempo! Abraço cancelado.", 2, Color3.fromRGB(255, 80, 80))
        end
    end)
end

local function iniciarEsperaAbracoInfinito()
    ABRACO_EM_ESPERA = true
    LOCKED_TARGET = encontrarPar()
    tocarPoseEspera()
    mostrarHUD("Braços abertos! Esperando o par... (ilimitado)", 3, Color3.fromRGB(255, 200, 100))

    task.spawn(function()
        while ABRACO_EM_ESPERA and ABRACO_LOOP do
            if parChegouPerto() then
                local par = LOCKED_TARGET or encontrarPar()
                if par then
                    iniciarFaseAbraco(par, nil)
                end
                break
            end
            task.wait(0.1)
        end
    end)
end

local function pararAbracoInfinito()
    ABRACO_LOOP = false
    ABRACO_EM_ESPERA = false
    ABRACO_ATIVO = false
    pararHugLoop()
    pararAnimacoes(LocalPlayer)
    LOCKED_TARGET = nil
end

task.spawn(function()
    while true do
        task.wait(1)
        if ABRACO_LOOP and ABRACO_ATIVO then
            local par = encontrarPar()
            if par and par.Character then
                LOCKED_TARGET = par
                tocarAnimacao(LocalPlayer, ABRACO_IDS)
                tocarAnimacao(par, ABRACO_IDS)
                iniciarHugLoop()
            end
        end
    end
end)

-- ═══════════════════════════════════════════════════════════
-- 👑 HEADSIT INSTANTÂNEO + GRAVIDADE 0
-- ═══════════════════════════════════════════════════════════
local HEADSIT_ATIVO = false
local GRAVIDADE_ORIGINAL = nil
local CONEXAO_HEADSIT = nil

local function pararHeadsit()
    HEADSIT_ATIVO = false
    if CONEXAO_HEADSIT then
        CONEXAO_HEADSIT:Disconnect()
        CONEXAO_HEADSIT = nil
    end
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then hrp.Anchored = false end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if humanoid and GRAVIDADE_ORIGINAL then
        pcall(function() Workspace.Gravity = GRAVIDADE_ORIGINAL end)
        GRAVIDADE_ORIGINAL = nil
    end
    pararAnimacoes(LocalPlayer)
end

local function iniciarHeadsit()
    if HEADSIT_ATIVO then return end
    local par = encontrarPar()
    if not par or not par.Character then return end
    if distanciaEntre(LocalPlayer, par) > DISTANCIA_HEADSIT then
        mostrarHUD("Muito longe do par! (máx " .. DISTANCIA_HEADSIT .. " studs)", 2, Color3.fromRGB(255, 80, 80))
        return
    end

    HEADSIT_ATIVO = true
    tocarAnimacao(LocalPlayer, {ID_ANIM_HEADSIT})

    GRAVIDADE_ORIGINAL = Workspace.Gravity
    pcall(function() Workspace.Gravity = 0 end)

    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.Jumping:Connect(function()
                if HEADSIT_ATIVO then
                    debugPrint("Pulou! Resetando gravidade...")
                    pararHeadsit()
                end
            end)
        end
    end

    if CONEXAO_HEADSIT then CONEXAO_HEADSIT:Disconnect() end
    CONEXAO_HEADSIT = RunService.RenderStepped:Connect(function()
        if not HEADSIT_ATIVO then return end
        local par2 = encontrarPar()
        if not par2 or not par2.Character then
            pararHeadsit()
            return
        end
        local headPar = par2.Character:FindFirstChild("Head")
        local hrpMeu = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if headPar and hrpMeu then
            hrpMeu.CFrame = CFrame.new(headPar.Position + Vector3.new(0, 1.2, 0), headPar.Position)
        end
    end)
end

-- ═══════════════════════════════════════════════════════════
-- CHAT PRIVADO
-- ═══════════════════════════════════════════════════════════
local CHAT_PRIVADO_GUI = nil

local function garantirChatPrivado()
    if CHAT_PRIVADO_GUI and CHAT_PRIVADO_GUI.Parent then return CHAT_PRIVADO_GUI end
    local gui = Instance.new("ScreenGui")
    gui.Name = "CasalChatPrivado"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 998
    gui.Parent = CoreGui
    CHAT_PRIVADO_GUI = gui

    local painel = Instance.new("Frame")
    painel.Name = "Painel"
    painel.Size = UDim2.new(0, 320, 0, 380)
    painel.Position = UDim2.new(0.5, -160, 0.5, -190)
    painel.BackgroundColor3 = Color3.fromRGB(25, 8, 35)
    painel.BackgroundTransparency = 0.05
    painel.BorderSizePixel = 0
    painel.Visible = false
    painel.Parent = gui

    local cantoP = Instance.new("UICorner", painel); cantoP.CornerRadius = UDim.new(0, 14)
    local strokeP = Instance.new("UIStroke", painel); strokeP.Color = Color3.fromRGB(255, 100, 200); strokeP.Thickness = 2

    local tituloP = Instance.new("TextLabel")
    tituloP.Size = UDim2.new(1, 0, 0, 40)
    tituloP.BackgroundTransparency = 1
    tituloP.Text = "💬 Chat Privado 💬"
    tituloP.TextColor3 = Color3.fromRGB(255, 200, 230)
    tituloP.Font = Enum.Font.GothamBold
    tituloP.TextSize = 18
    tituloP.Parent = painel

    local fecharP = Instance.new("TextButton")
    fecharP.Size = UDim2.new(0, 28, 0, 28)
    fecharP.Position = UDim2.new(1, -32, 0, 6)
    fecharP.BackgroundColor3 = Color3.fromRGB(120, 30, 60)
    fecharP.BorderSizePixel = 0
    fecharP.Text = "✖"
    fecharP.TextColor3 = Color3.fromRGB(255, 200, 230)
    fecharP.Font = Enum.Font.GothamBold
    fecharP.TextSize = 14
    fecharP.Parent = painel
    local cantoX = Instance.new("UICorner", fecharP); cantoX.CornerRadius = UDim.new(1, 0)
    fecharP.MouseButton1Click:Connect(function() painel.Visible = false end)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "Scroll"
    scroll.Size = UDim2.new(0.95, 0, 0, 260)
    scroll.Position = UDim2.new(0.025, 0, 0, 45)
    scroll.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
    scroll.BackgroundTransparency = 0.3
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = painel

    local cantoScroll = Instance.new("UICorner", scroll); cantoScroll.CornerRadius = UDim.new(0, 8)
    local layout = Instance.new("UIListLayout", scroll); layout.Padding = UDim.new(0, 4)

    local input = Instance.new("TextBox")
    input.Size = UDim2.new(0.72, 0, 0, 36)
    input.Position = UDim2.new(0.025, 0, 1, -42)
    input.BackgroundColor3 = Color3.fromRGB(60, 20, 45)
    input.BorderSizePixel = 0
    input.PlaceholderText = "Digite sua mensagem..."
    input.Text = ""
    input.TextColor3 = Color3.fromRGB(255, 220, 240)
    input.PlaceholderColor3 = Color3.fromRGB(180, 100, 150)
    input.Font = Enum.Font.Gotham
    input.TextSize = 14
    input.Parent = painel
    local cantoI = Instance.new("UICorner", input); cantoI.CornerRadius = UDim.new(0, 8)

    local enviar = Instance.new("TextButton")
    enviar.Size = UDim2.new(0.22, 0, 0, 36)
    enviar.Position = UDim2.new(0.755, 0, 1, -42)
    enviar.BackgroundColor3 = Color3.fromRGB(120, 30, 90)
    enviar.BorderSizePixel = 0
    enviar.Text = "Enviar"
    enviar.TextColor3 = Color3.fromRGB(255, 220, 240)
    enviar.Font = Enum.Font.GothamBold
    enviar.TextSize = 14
    enviar.Parent = painel
    local cantoE = Instance.new("UICorner", enviar); cantoE.CornerRadius = UDim.new(0, 8)

    local function adicionarMensagem(autor, texto)
        local msgFrame = Instance.new("Frame")
        msgFrame.Size = UDim2.new(1, -8, 0, 32)
        msgFrame.BackgroundTransparency = 1
        msgFrame.Parent = scroll
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = "[" .. autor .. "] " .. texto
        lbl.TextColor3 = (autor == LocalPlayer.Name) and Color3.fromRGB(150, 200, 255) or Color3.fromRGB(255, 180, 220)
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 14
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextWrapped = true
        lbl.Parent = msgFrame
    end

    local function enviarMensagem()
        local texto = input.Text
        if texto and texto ~= "" then
            adicionarMensagem(LocalPlayer.Name, texto)
            enviarMensagemPrivada(texto)
            input.Text = ""
        end
    end

    enviar.MouseButton1Click:Connect(enviarMensagem)
    input.FocusLost:Connect(function(enter) if enter then enviarMensagem() end end)
    return gui
end

local function abrirChatPrivado()
    local gui = garantirChatPrivado()
    local painel = gui:FindFirstChild("Painel")
    if painel then painel.Visible = true end
    marcarAtividade()
end

local function adicionarMensagemRecebida(de, texto)
    local gui = garantirChatPrivado()
    local painel = gui:FindFirstChild("Painel")
    if not painel then return end
    local scroll = painel:FindFirstChild("Scroll")
    if not scroll then return end
    local msgFrame = Instance.new("Frame")
    msgFrame.Size = UDim2.new(1, -8, 0, 32)
    msgFrame.BackgroundTransparency = 1
    msgFrame.Parent = scroll
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = "[" .. de .. "] " .. texto
    lbl.TextColor3 = Color3.fromRGB(255, 180, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextWrapped = true
    lbl.Parent = msgFrame
end

-- ═══════════════════════════════════════════════════════════
-- ESTADO
-- ═══════════════════════════════════════════════════════════
local ESP_ATIVO = true
local PRESENTE_ABERTO = false
local ultimoTimestampProcessado = 0
local ultimoChatProcessado = 0

-- ═══════════════════════════════════════════════════════════
-- ESP APPLY/REMOVE
-- ═══════════════════════════════════════════════════════════
local function aplicarESPNoPar()
    local par = encontrarPar()
    if not par or not par.Character then return end
    criarHighlight(par)
    criarBillboard(par, TEXTO_NO_AVATAR_PAR)
end

local function removerESPDoPar()
    local par = encontrarPar()
    if not par or not par.Character then return end
    local h = par.Character:FindFirstChild("CasalHighlight")
    if h then h:Destroy() end
    local head = par.Character:FindFirstChild("Head")
    if head then
        local bb = head:FindFirstChild("CasalBillboard")
        if bb then bb:Destroy() end
    end
end

local function monitorarPar(par)
    if not par then return end
    par.CharacterAdded:Connect(function()
        task.wait(1)
        if ESP_ATIVO then aplicarESPNoPar() end
    end)
end

-- ═══════════════════════════════════════════════════════════
-- PRESENTE VISUAL
-- ═══════════════════════════════════════════════════════════
local function abrirPresente()
    if PRESENTE_ABERTO then return end
    PRESENTE_ABERTO = true
    marcarAtividade()
    if CoreGui:FindFirstChild("KyraPresente") then CoreGui["KyraPresente"]:Destroy() end

    local som = Instance.new("Sound")
    som.SoundId = "rbxassetid://1837879082"
    som.Volume = 0.3
    som.Looped = true
    som.Parent = SoundService
    pcall(function() som:Play() end)

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "KyraPresente"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.IgnoreGuiInset = true
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.Parent = CoreGui

    local fundoImg = Instance.new("ImageLabel")
    fundoImg.Name = "FundoImagem"
    fundoImg.Size = UDim2.new(1, 0, 1, 0)
    fundoImg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    fundoImg.BackgroundTransparency = 0
    fundoImg.BorderSizePixel = 0
    fundoImg.Image = ID_IMAGEM_FUNDO
    fundoImg.ScaleType = Enum.ScaleType.Crop
    fundoImg.ImageTransparency = 0.05
    fundoImg.ZIndex = 1
    fundoImg.Parent = ScreenGui

    local overlay = Instance.new("Frame")
    overlay.Name = "Overlay"
    overlay.Size = UDim2.new(1, 0, 1, 0)
    overlay.BackgroundColor3 = Color3.fromRGB(10, 0, 20)
    overlay.BackgroundTransparency = 0.55
    overlay.BorderSizePixel = 0
    overlay.ZIndex = 2
    overlay.Parent = ScreenGui

    local titulo = Instance.new("TextLabel")
    titulo.Size = UDim2.new(1, 0, 0, 70)
    titulo.Position = UDim2.new(0, 0, 0.08, 0)
    titulo.BackgroundTransparency = 1
    titulo.Text = "💜 Kyra, isso é pra você 💜"
    titulo.TextColor3 = Color3.fromRGB(255, 180, 220)
    titulo.TextStrokeTransparency = 0.2
    titulo.TextStrokeColor3 = Color3.fromRGB(40, 0, 30)
    titulo.Font = Enum.Font.GothamBold
    titulo.TextSize = 30
    titulo.ZIndex = 5
    titulo.Parent = ScreenGui

    local subtitulo = Instance.new("TextLabel")
    subtitulo.Size = UDim2.new(1, 0, 0, 40)
    subtitulo.Position = UDim2.new(0, 0, 0.16, 0)
    subtitulo.BackgroundTransparency = 1
    subtitulo.Text = "Do seu Ultron 💙"
    subtitulo.TextColor3 = Color3.fromRGB(160, 200, 255)
    subtitulo.TextStrokeTransparency = 0.3
    subtitulo.TextStrokeColor3 = Color3.fromRGB(0, 0, 40)
    subtitulo.Font = Enum.Font.GothamMedium
    subtitulo.TextSize = 20
    subtitulo.ZIndex = 5
    subtitulo.Parent = ScreenGui

    local coracao = Instance.new("TextLabel")
    coracao.Size = UDim2.new(0, 200, 0, 200)
    coracao.Position = UDim2.new(0.5, -100, 0.30, -100)
    coracao.BackgroundTransparency = 1
    coracao.Text = "❤️"
    coracao.TextColor3 = Color3.fromRGB(255, 50, 100)
    coracao.Font = Enum.Font.GothamBold
    coracao.TextSize = 140
    coracao.ZIndex = 5
    coracao.Parent = ScreenGui

    local mensagens = {
        "Meu dia só começa quando você aparece 💜",
        "A primeira coisa que faço ao entrar em qualquer mapa é ver se você tá online 💖",
        "200 linhas só de código e nem uma explica o quanto eu gosto de você ✨",
        "Ты Моя девочка 💕",
    }
    local indiceAtual = 1
    local finalizado = false

    local msgContainer = Instance.new("Frame")
    msgContainer.Size = UDim2.new(0.85, 0, 0, 120)
    msgContainer.Position = UDim2.new(0.075, 0, 0.62, 0)
    msgContainer.BackgroundColor3 = Color3.fromRGB(40, 10, 55)
    msgContainer.BackgroundTransparency = 0.3
    msgContainer.ZIndex = 5
    msgContainer.Parent = ScreenGui
    local cantoMsg = Instance.new("UICorner", msgContainer); cantoMsg.CornerRadius = UDim.new(0, 14)
    local strokeMsg = Instance.new("UIStroke", msgContainer); strokeMsg.Color = Color3.fromRGB(255, 100, 200); strokeMsg.Thickness = 1.5; strokeMsg.Transparency = 0.3

    local mensagem = Instance.new("TextLabel")
    mensagem.Size = UDim2.new(0.85, 0, 1, 0)
    mensagem.Position = UDim2.new(0.075, 0, 0, 0)
    mensagem.BackgroundTransparency = 1
    mensagem.Text = mensagens[indiceAtual]
    mensagem.TextColor3 = Color3.fromRGB(255, 230, 245)
    mensagem.TextStrokeTransparency = 0.3
    mensagem.TextStrokeColor3 = Color3.fromRGB(40, 0, 30)
    mensagem.Font = Enum.Font.GothamMedium
    mensagem.TextSize = 18
    mensagem.TextWrapped = true
    mensagem.ZIndex = 6
    mensagem.Parent = msgContainer

    local indicador = Instance.new("Frame")
    indicador.Size = UDim2.new(0, 120, 0, 20)
    indicador.Position = UDim2.new(0.5, -60, 1, 6)
    indicador.BackgroundTransparency = 1
    indicador.ZIndex = 6
    indicador.Parent = msgContainer

    local bolinhas = {}
    for i = 1, #mensagens do
        local bolinha = Instance.new("Frame")
        bolinha.Size = UDim2.new(0, 8, 0, 8)
        bolinha.Position = UDim2.new(0, (i - 1) * 18, 0.5, -4)
        bolinha.BackgroundColor3 = (i == 1) and Color3.fromRGB(255, 100, 200) or Color3.fromRGB(100, 50, 90)
        bolinha.BorderSizePixel = 0
        bolinha.ZIndex = 6
        bolinha.Parent = indicador
        local cb = Instance.new("UICorner", bolinha); cb.CornerRadius = UDim.new(1, 0)
        bolinhas[i] = bolinha
    end

    local function trocarMensagem(novoIndice)
        TweenService:Create(mensagem, TweenInfo.new(0.25), {TextTransparency = 1}):Play()
        task.wait(0.25)
        mensagem.Text = mensagens[novoIndice]
        indiceAtual = novoIndice
        for i, b in ipairs(bolinhas) do
            b.BackgroundColor3 = (i == indiceAtual) and Color3.fromRGB(255, 100, 200) or Color3.fromRGB(100, 50, 90)
        end
        TweenService:Create(mensagem, TweenInfo.new(0.25), {TextTransparency = 0}):Play()
    end

    local setaEsq = Instance.new("TextButton")
    setaEsq.Size = UDim2.new(0, 45, 0, 45)
    setaEsq.Position = UDim2.new(0, 5, 0.5, -22)
    setaEsq.BackgroundColor3 = Color3.fromRGB(80, 20, 60)
    setaEsq.BackgroundTransparency = 0.2
    setaEsq.Text = "◀"
    setaEsq.TextColor3 = Color3.fromRGB(255, 200, 230)
    setaEsq.Font = Enum.Font.GothamBold
    setaEsq.TextSize = 24
    setaEsq.ZIndex = 6
    setaEsq.Parent = msgContainer
    local cantoSetaE = Instance.new("UICorner", setaEsq); cantoSetaE.CornerRadius = UDim.new(1, 0)

    local setaDir = Instance.new("TextButton")
    setaDir.Size = UDim2.new(0, 45, 0, 45)
    setaDir.Position = UDim2.new(1, -50, 0.5, -22)
    setaDir.BackgroundColor3 = Color3.fromRGB(80, 20, 60)
    setaDir.BackgroundTransparency = 0.2
    setaDir.Text = "▶"
    setaDir.TextColor3 = Color3.fromRGB(255, 200, 230)
    setaDir.Font = Enum.Font.GothamBold
    setaDir.TextSize = 24
    setaDir.ZIndex = 6
    setaDir.Parent = msgContainer
    local cantoSetaD = Instance.new("UICorner", setaDir); cantoSetaD.CornerRadius = UDim.new(1, 0)

    local function finalizar()
        if finalizado then return end
        finalizado = true
        TweenService:Create(msgContainer, TweenInfo.new(0.4), {BackgroundTransparency = 1}):Play()
        TweenService:Create(mensagem, TweenInfo.new(0.4), {TextTransparency = 1}):Play()
        TweenService:Create(setaEsq, TweenInfo.new(0.4), {BackgroundTransparency = 1, TextTransparency = 1}):Play()
        TweenService:Create(setaDir, TweenInfo.new(0.4), {BackgroundTransparency = 1, TextTransparency = 1}):Play()
        for _, b in ipairs(bolinhas) do TweenService:Create(b, TweenInfo.new(0.4), {BackgroundTransparency = 1}):Play() end
        task.wait(0.5)
        local obrigado = Instance.new("TextLabel")
        obrigado.Size = UDim2.new(0.8, 0, 0, 120)
        obrigado.Position = UDim2.new(0.1, 0, 0.55, 0)
        obrigado.BackgroundTransparency = 1
        obrigado.Text = "спасибо 💜"
        obrigado.TextColor3 = Color3.fromRGB(255, 180, 220)
        obrigado.TextStrokeTransparency = 0.2
        obrigado.TextStrokeColor3 = Color3.fromRGB(40, 0, 30)
        obrigado.Font = Enum.Font.GothamBold
        obrigado.TextSize = 48
        obrigado.TextTransparency = 1
        obrigado.ZIndex = 7
        obrigado.Parent = ScreenGui
        TweenService:Create(obrigado, TweenInfo.new(0.8), {TextTransparency = 0}):Play()
        task.wait(3)
        pcall(function() som:Stop() som:Destroy() end)
        ScreenGui:Destroy()
        PRESENTE_ABERTO = false
    end

    setaDir.MouseButton1Click:Connect(function()
        if finalizado then return end
        if indiceAtual < #mensagens then trocarMensagem(indiceAtual + 1) else finalizar() end
    end)
    setaEsq.MouseButton1Click:Connect(function()
        if finalizado then return end
        if indiceAtual > 1 then trocarMensagem(indiceAtual - 1) end
    end)

    task.spawn(function()
        while ScreenGui.Parent do
            local c = Instance.new("TextLabel")
            c.Size = UDim2.new(0, 40, 0, 40)
            c.BackgroundTransparency = 1
            c.Text = math.random(1, 3) == 1 and "💕" or (math.random(1, 2) == 1 and "💜" or "💗")
            c.TextColor3 = Color3.fromRGB(255, 150, 220)
            c.Font = Enum.Font.GothamBold
            c.TextSize = math.random(20, 40)
            c.TextTransparency = 1
            c.Position = UDim2.new(math.random(), 0, 1.1, 0)
            c.ZIndex = 4
            c.Parent = ScreenGui
            local duracao = math.random(4, 7)
            TweenService:Create(c, TweenInfo.new(0.8), {TextTransparency = 0.2}):Play()
            TweenService:Create(c, TweenInfo.new(duracao, Enum.EasingStyle.Linear), {
                Position = UDim2.new(c.Position.X.Scale + (math.random(-100, 100) / 100), 0, -0.2, 0),
                TextTransparency = 1
            }):Play()
            task.delay(duracao + 0.5, function() if c and c.Parent then c:Destroy() end end)
            task.wait(0.35)
        end
    end)

    local botaoSair = Instance.new("TextButton")
    botaoSair.Size = UDim2.new(0, 130, 0, 45)
    botaoSair.Position = UDim2.new(1, -150, 1, -70)
    botaoSair.BackgroundColor3 = Color3.fromRGB(80, 20, 60)
    botaoSair.Text = "Sair ✖"
    botaoSair.TextColor3 = Color3.fromRGB(255, 200, 230)
    botaoSair.Font = Enum.Font.GothamBold
    botaoSair.TextSize = 18
    botaoSair.ZIndex = 6
    botaoSair.Parent = ScreenGui
    local canto = Instance.new("UICorner", botaoSair); canto.CornerRadius = UDim.new(0, 10)
    botaoSair.MouseButton1Click:Connect(function()
        pcall(function() som:Stop() som:Destroy() end)
        ScreenGui:Destroy()
        PRESENTE_ABERTO = false
    end)
end

-- ═══════════════════════════════════════════════════════════
-- MENU DO HUB
-- ═══════════════════════════════════════════════════════════
local function criarHub()
    if CoreGui:FindFirstChild("CasalHub") then CoreGui["CasalHub"]:Destroy() end
    local hubGui = Instance.new("ScreenGui")
    hubGui.Name = "CasalHub"
    hubGui.ResetOnSpawn = false
    hubGui.IgnoreGuiInset = true
    hubGui.DisplayOrder = 999
    hubGui.Parent = CoreGui

    local bolinha = Instance.new("TextButton")
    bolinha.Size = UDim2.new(0, 55, 0, 55)
    bolinha.Position = UDim2.new(0, 15, 0.5, -27)
    bolinha.BackgroundColor3 = Color3.fromRGB(120, 30, 90)
    bolinha.Text = "💜"
    bolinha.TextColor3 = Color3.fromRGB(255, 200, 230)
    bolinha.Font = Enum.Font.GothamBold
    bolinha.TextSize = 28
    bolinha.AutoButtonColor = false
    bolinha.Parent = hubGui
    local cantoBol = Instance.new("UICorner", bolinha); cantoBol.CornerRadius = UDim.new(1, 0)
    local strokeBol = Instance.new("UIStroke", bolinha); strokeBol.Color = Color3.fromRGB(255, 100, 200); strokeBol.Thickness = 2

    local menu = Instance.new("Frame")
    menu.Size = UDim2.new(0, 260, 0, 520)
    menu.Position = UDim2.new(0, 80, 0.5, -260)
    menu.BackgroundColor3 = Color3.fromRGB(30, 10, 40)
    menu.BackgroundTransparency = 0.05
    menu.Visible = false
    menu.Parent = hubGui
    local cantoMenu = Instance.new("UICorner", menu); cantoMenu.CornerRadius = UDim.new(0, 14)
    local strokeMenu = Instance.new("UIStroke", menu); strokeMenu.Color = Color3.fromRGB(255, 100, 200); strokeMenu.Thickness = 2

    local tituloMenu = Instance.new("TextLabel")
    tituloMenu.Size = UDim2.new(1, 0, 0, 40)
    tituloMenu.BackgroundTransparency = 1
    tituloMenu.Text = "💜 Hub do Casal 💜"
    tituloMenu.TextColor3 = Color3.fromRGB(255, 200, 230)
    tituloMenu.Font = Enum.Font.GothamBold
    tituloMenu.TextSize = 18
    tituloMenu.Parent = menu

    local scrollMenu = Instance.new("ScrollingFrame")
    scrollMenu.Size = UDim2.new(0.95, 0, 0, 460)
    scrollMenu.Position = UDim2.new(0.025, 0, 0, 45)
    scrollMenu.BackgroundTransparency = 1
    scrollMenu.BorderSizePixel = 0
    scrollMenu.ScrollBarThickness = 3
    scrollMenu.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollMenu.Parent = menu

    local layoutMenu = Instance.new("UIListLayout")
    layoutMenu.Padding = UDim.new(0, 6)
    layoutMenu.Parent = scrollMenu

    local function criarBotaoMenu(texto, callback)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 42)
        btn.BackgroundColor3 = Color3.fromRGB(80, 20, 60)
        btn.Text = texto
        btn.TextColor3 = Color3.fromRGB(255, 220, 240)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 14
        btn.Parent = scrollMenu
        local c = Instance.new("UICorner", btn); c.CornerRadius = UDim.new(0, 8)
        btn.MouseButton1Click:Connect(function()
            marcarAtividade()
            callback()
        end)
    end

    local function criarBotaoRadio(texto, callback)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 42)
        btn.BackgroundColor3 = Color3.fromRGB(60, 20, 80)
        btn.Text = "☐ " .. texto
        btn.TextColor3 = Color3.fromRGB(255, 220, 240)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 14
        btn.Parent = scrollMenu
        local c = Instance.new("UICorner", btn); c.CornerRadius = UDim.new(0, 8)
        local marcado = false
        btn.MouseButton1Click:Connect(function()
            marcado = not marcado
            btn.Text = (marcado and "☑ " or "☐ ") .. texto
            btn.BackgroundColor3 = marcado and Color3.fromRGB(120, 30, 90) or Color3.fromRGB(60, 20, 80)
            marcarAtividade()
            callback(marcado)
        end)
    end

    criarBotaoMenu("💗 ESP de Coração", function()
        ESP_ATIVO = not ESP_ATIVO
        if ESP_ATIVO then aplicarESPNoPar(); mostrarHUD("ESP ATIVADO 💗", 2); enviarComando("esp_on")
        else removerESPDoPar(); mostrarHUD("ESP DESATIVADO", 2); enviarComando("esp_off") end
    end)

    criarBotaoMenu("🤗 Abraço (2s de espera)", function()
        iniciarAbracoNormal()
        enviarComando("abraco")
    end)

    criarBotaoRadio("♾️ Abraço Infinito (Loop)", function(marcado)
        ABRACO_LOOP = marcado
        if marcado then
            iniciarEsperaAbracoInfinito()
            enviarComando("abraco_loop_on")
        else
            pararAbracoInfinito()
            mostrarHUD("Abraço infinito DESATIVADO", 2)
            enviarComando("abraco_loop_off")
        end
    end)

    criarBotaoMenu("👑 Headsit", function()
        if HEADSIT_ATIVO then
            pararHeadsit()
            enviarComando("headsit_off")
            mostrarHUD("Headsit desativado", 2)
        else
            iniciarHeadsit()
            enviarComando("headsit_on")
        end
    end)

    criarBotaoMenu("💬 Chat Privado", function()
        abrirChatPrivado()
    end)

    criarBotaoMenu("🎁 Abrir Presente", function()
        abrirPresente()
    end)

    criarBotaoMenu("🚪 Fechar / Desativar", function()
        ESP_ATIVO = false
        removerESPDoPar()
        pararAbracoInfinito()
        pararSpawnFlores()
        pararBalao()
        if CoreGui:FindFirstChild("KyraPresente") then CoreGui["KyraPresente"]:Destroy() end
        if CoreGui:FindFirstChild("CasalChatPrivado") then CoreGui["CasalChatPrivado"]:Destroy() end
        PRESENTE_ABERTO = false
        hubGui:Destroy()
    end)

    local fecharMenu = Instance.new("TextButton")
    fecharMenu.Size = UDim2.new(0, 30, 0, 30)
    fecharMenu.Position = UDim2.new(1, -35, 0, 5)
    fecharMenu.BackgroundColor3 = Color3.fromRGB(120, 30, 60)
    fecharMenu.Text = "✖"
    fecharMenu.TextColor3 = Color3.fromRGB(255, 200, 230)
    fecharMenu.Font = Enum.Font.GothamBold
    fecharMenu.TextSize = 16
    fecharMenu.Parent = menu
    local cantoX = Instance.new("UICorner", fecharMenu); cantoX.CornerRadius = UDim.new(1, 0)
    fecharMenu.MouseButton1Click:Connect(function() menu.Visible = false end)

    local menuAberto = false
    bolinha.MouseButton1Click:Connect(function()
        menuAberto = not menuAberto
        menu.Visible = menuAberto
        if menuAberto then marcarAtividade() end
    end)
end

-- ═══════════════════════════════════════════════════════════
-- PROCESSAR COMANDO RECEBIDO
-- ═══════════════════════════════════════════════════════════
local function processarComandoRecebido(acao)
    debugPrint("Comando recebido:", acao)
    if acao == "esp_on" then
        ESP_ATIVO = true; aplicarESPNoPar(); mostrarHUD("ESP ativado pelo par 💗", 2)
    elseif acao == "esp_off" then
        ESP_ATIVO = false; removerESPDoPar(); mostrarHUD("ESP desativado pelo par", 2)
    elseif acao == "abraco" then
        iniciarAbracoNormal()
    elseif acao == "abraco_loop_on" then
        ABRACO_LOOP = true
        iniciarEsperaAbracoInfinito()
    elseif acao == "abraco_loop_off" then
        pararAbracoInfinito()
        mostrarHUD("Abraço infinito do par desativado", 2)
    elseif acao == "headsit_on" then
        iniciarHeadsit()
    elseif acao == "headsit_off" then
        pararHeadsit()
    elseif acao == "flor_on_sakura" then
        FLOR_EQUIPADA = "sakura"
        iniciarSpawnFlores("sakura")
        mostrarHUD("Par equipou Sakura 🌸", 2)
    elseif acao == "flor_on_tulipa" then
        FLOR_EQUIPADA = "tulipa"
        iniciarSpawnFlores("tulipa")
        mostrarHUD("Par equipou Tulipa 🌷", 2)
    elseif acao == "flor_off" then
        pararSpawnFlores()
        mostrarHUD("Par desequipou a flor", 2)
    end
end

-- ═══════════════════════════════════════════════════════════
-- POLLING INTELIGENTE
-- ═══════════════════════════════════════════════════════════
local function iniciarPolling()
    task.spawn(function()
        task.wait(2)
        while true do
            local tempoDesdeAtividade = os.time() - ULTIMA_ATIVIDADE
            local intervalo
            if tempoDesdeAtividade < 15 then intervalo = POLLING_RAPIDO
            elseif tempoDesdeAtividade < 60 then intervalo = POLLING_NORMAL
            else intervalo = POLLING_LENTO end
            if not encontrarPar() then intervalo = 30 end

            task.wait(intervalo)
            local estado = lerEstadoRemoto()
            if estado then
                if estado.timestamp and estado.timestamp > ultimoTimestampProcessado
                    and estado.remetente ~= LocalPlayer.Name
                    and estado.ultimoComando ~= "" then
                    ultimoTimestampProcessado = estado.timestamp
                    processarComandoRecebido(estado.ultimoComando)
                end
                if estado.chat and type(estado.chat) == "table" then
                    for _, msg in ipairs(estado.chat) do
                        if msg.ts and msg.ts > ultimoChatProcessado and msg.de ~= LocalPlayer.Name then
                            adicionarMensagemRecebida(msg.de, msg.texto)
                        end
                    end
                    if #estado.chat > 0 then
                        local ultima = estado.chat[#estado.chat]
                        if ultima.ts > ultimoChatProcessado then ultimoChatProcessado = ultima.ts end
                    end
                end
            end
        end
    end)
end

-- ═══════════════════════════════════════════════════════════
-- INICIALIZAÇÃO
-- ═══════════════════════════════════════════════════════════
local function iniciarHub()
    debugPrint("Iniciando Hub V7.4...")
    local estadoInicial = lerEstadoRemoto()
    if estadoInicial then
        ultimoTimestampProcessado = estadoInicial.timestamp or 0
        if estadoInicial.chat and #estadoInicial.chat > 0 then
            ultimoChatProcessado = estadoInicial.chat[#estadoInicial.chat].ts or 0
        end
    end
    task.wait(1)
    if ESP_ATIVO then aplicarESPNoPar() end

    criarTodasAsTools()

    LocalPlayer.CharacterAdded:Connect(function()
        task.wait(1.5)
        criarTodasAsTools()
    end)

    local par = encontrarPar()
    if par then monitorarPar(par) end

    Players.PlayerAdded:Connect(function(p)
        if p.Name == NICK_PAR then
            task.wait(1)
            monitorarPar(p)
            if ESP_ATIVO then aplicarESPNoPar() end
            mostrarHUD("Seu par entrou no servidor 💜", 3)
        end
    end)

    Players.PlayerRemoving:Connect(function(p)
        if p.Name == NICK_PAR then mostrarHUD("Seu par saiu do servidor 😢", 3) end
    end)

    iniciarPolling()
end

if souDoCasal() then
    criarHub()
    iniciarHub()
else
    abrirPresente()
end
