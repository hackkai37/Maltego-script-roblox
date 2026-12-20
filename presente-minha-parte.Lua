--[[
    ═══════════════════════════════════════════════════════════
    💜 HUB DE CASAL - V7.11 (FLORES VISÍVEIS + HEADSIT FIX) 💜
    ═══════════════════════════════════════════════════════════
    - Flores visíveis pros dois clientes (JSONBin sincroniza)
    - Headsit: HRP anchored, posição certa (em cima da cabeça)
    - Headsit: sem teleporte (Heartbeat + Anchored)
    - Abraço infinito: para animação dos dois ao desativar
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
local ID_ANIM_HEADSIT = "rbxassetid://178130996"
local ID_ANIM_ESPERA_ABRACO = "rbxassetid://95329785491301"
local ID_ANIM_ESPERA_FALLBACK = "rbxassetid://507770239"
local ABRACO_IDS = {
    "rbxassetid://283545583",
    "rbxassetid://225975820",
}

-- 🌸 IDs 3D das flores
local MESH_ROSA = "rbxassetid://17640172681"
local TEXTURE_ROSA = "rbxassetid://17640172677"

local MESH_TULIPA = "rbxassetid://17640172661"
local TEXTURE_TULIPA = "rbxassetid://17640172677"

-- 🎈 Balão
local MESH_BALAO = "rbxassetid://146063878"
local TEXTURE_BALAO = "rbxassetid://146063910"

-- ⭐ GRIP (só posição)
local GRIP_FLOR = Vector3.new(0, -1, 0)
local GRIP_BALAO = Vector3.new(0, -2, 0)

-- 🌸 Flores caindo
local MIN_FLORES_SAKURA = 10
local MAX_FLORES_SAKURA = 10
local MIN_FLORES_TULIPA = 2
local MAX_FLORES_TULIPA = 5
local RAIO_MIN_FLOR = 5
local RAIO_MAX_FLOR = 8
local TEMPO_QUEDA_FLOR = 4
local TAMANHO_FLOR = 0.6
local DISTANCIA_SUMIR_FLOR = 40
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
-- 🌸 FLORES CAINDO (agora com sync pros 2 clientes)
-- ═══════════════════════════════════════════════════════════
local FLOR_LOOP_ATIVO = false
local FLORES_NO_CHAO = {}
local FLOR_ATUAL_REMOTA = nil -- qual flor o OUTRO player tá equipada (sync via JSONBin)

local function criarFlorSakura(posicao, alturaQueda)
    local parte = Instance.new("Part")
    parte.Name = "CasalFlor_sakura"
    parte.Size = Vector3.new(TAMANHO_FLOR, TAMANHO_FLOR, TAMANHO_FLOR)
    parte.Anchored = true
    parte.CanCollide = false
    parte.Material = Enum.Material.SmoothPlastic
    parte.Color = Color3.fromRGB(255, 200, 220)
    parte.Transparency = 1
    parte.CFrame = CFrame.new(posicao + Vector3.new(0, alturaQueda or 30, 0))
    parte.Parent = Workspace

    local sg = Instance.new("SurfaceGui")
    sg.Face = Enum.NormalId.Top
    sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    sg.PixelsPerStud = 100
    sg.Parent = parte

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = "🌸"
    lbl.TextColor3 = Color3.fromRGB(255, 180, 210)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 40
    lbl.TextScaled = true
    lbl.Parent = sg

    local alvoPos = posicao + Vector3.new(0, TAMANHO_FLOR/2, 0)
    local tweenInfo = TweenInfo.new(TEMPO_QUEDA_FLOR, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    local tween = TweenService:Create(parte, tweenInfo, { CFrame = CFrame.new(alvoPos) })
    tween:Play()

    table.insert(FLORES_NO_CHAO, parte)
    return parte
end

local function criarFlorTulipa3D(posicao, alturaQueda)
    local parte = Instance.new("MeshPart")
    parte.Name = "CasalFlor_tulipa"
    parte.MeshId = MESH_TULIPA
    parte.TextureID = TEXTURE_TULIPA
    parte.Size = Vector3.new(TAMANHO_FLOR, TAMANHO_FLOR, TAMANHO_FLOR)
    parte.Anchored = true
    parte.CanCollide = false
    parte.Material = Enum.Material.SmoothPlastic
    parte.CFrame = CFrame.new(posicao + Vector3.new(0, alturaQueda or 30, 0))
    parte.Parent = Workspace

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

    local qtd
    if tipo == "sakura" then
        qtd = math.random(MIN_FLORES_SAKURA, MAX_FLORES_SAKURA)
    else
        qtd = math.random(MIN_FLORES_TULIPA, MAX_FLORES_TULIPA)
    end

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
        if result then posicao = result.Position end

        task.spawn(function()
            if tipo == "sakura" then
                criarFlorSakura(posicao, 30 + math.random(0, 10))
            else
                criarFlorTulipa3D(posicao, 30 + math.random(0, 10))
            end
        end)

        task.wait(0.2)
    end
end

local function toolEquipadaNoCharacter()
    local char = LocalPlayer.Character
    if not char then return nil end
    if char:FindFirstChild("Rosa") then return "sakura" end
    if char:FindFirstChild("Tulipa") then return "tulipa" end
    return nil
end

-- ⭐ Loop de spawn: spawna flores pra MIM e pro PAR (cada um na sua tela)
local function iniciarSpawnFlores()
    if FLOR_LOOP_ATIVO then return end
    FLOR_LOOP_ATIVO = true

    task.spawn(function()
        while FLOR_LOOP_ATIVO do
            local tipoMeu = toolEquipadaNoCharacter()
            local par = encontrarPar()

            if tipoMeu then
                spawnarFloresEmVolta(LocalPlayer, tipoMeu)
                if par then spawnarFloresEmVolta(par, tipoMeu) end
            end

            -- ⭐ Se o par tem flor equipada (sincronizado via JSONBin), spawna na minha tela também
            if FLOR_ATUAL_REMOTA and par then
                spawnarFloresEmVolta(par, FLOR_ATUAL_REMOTA)
            end

            if not tipoMeu and not FLOR_ATUAL_REMOTA then
                FLOR_LOOP_ATIVO = false
                break
            end
            task.wait(INTERVALO_SPAWN_FLOR)
        end
    end)
end

local function pararSpawnFlores()
    FLOR_LOOP_ATIVO = false
    FLOR_ATUAL_REMOTA = nil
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
-- 🌸 TOOLS
-- ═══════════════════════════════════════════════════════════
local function criarHandleComMesh(tool, meshId, textureId, escala, size)
    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = size or Vector3.new(1, 1, 1)
    handle.Transparency = 0
    handle.CanCollide = false
    handle.Anchored = false
    handle.Massless = true
    handle.Material = Enum.Material.SmoothPlastic
    handle.Parent = tool

    local mesh = Instance.new("SpecialMesh")
    mesh.MeshId = meshId
    mesh.TextureId = textureId or ""
    mesh.Scale = escala or Vector3.new(1, 1, 1)
    mesh.Parent = handle

    return handle
end

local function removerToolAntiga(nome)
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
end

local function criarToolFlor(tipo, nome)
    removerToolAntiga(nome)
    local tool = Instance.new("Tool")
    tool.Name = nome
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.ToolTip = "Equipar " .. nome

    tool.GripPos = GRIP_FLOR

    if tipo == "sakura" then
        criarHandleComMesh(tool, MESH_ROSA, TEXTURE_ROSA, Vector3.new(1, 1, 1), Vector3.new(1, 1, 1))
    else
        criarHandleComMesh(tool, MESH_TULIPA, TEXTURE_TULIPA, Vector3.new(1, 1, 1), Vector3.new(1, 1, 1))
    end

    tool.Equipped:Connect(function()
        iniciarSpawnFlores()
        mostrarHUD("🌸 Flores de " .. nome .. " ativadas!", 2)
        enviarComando("flor_on_" .. tipo)
    end)

    tool.Unequipped:Connect(function()
        mostrarHUD("Flor desequipada", 2)
        enviarComando("flor_off")
    end)

    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if backpack then tool.Parent = backpack
    else
        local char = LocalPlayer.Character
        if char then tool.Parent = char end
    end
end

local function criarToolBalao()
    removerToolAntiga("Balao")
    local tool = Instance.new("Tool")
    tool.Name = "Balao"
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.ToolTip = "Equipar Balao de Coração"

    tool.GripPos = GRIP_BALAO

    criarHandleComMesh(tool, MESH_BALAO, TEXTURE_BALAO, Vector3.new(2, 2, 2), Vector3.new(1, 1, 1))

    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if backpack then tool.Parent = backpack
    else
        local char = LocalPlayer.Character
        if char then tool.Parent = char end
    end
end

local function criarTodasAsTools()
    if not LocalPlayer:FindFirstChild("Backpack") then
        pcall(function() LocalPlayer:WaitForChild("Backpack", 5) end)
    end
    criarToolFlor("sakura", "Rosa")
    criarToolFlor("tulipa", "Tulipa")
    criarToolBalao()
    debugPrint("Tools criadas")
end

-- ═══════════════════════════════════════════════════════════
-- ABRAÇO (corrigido - para animação dos dois ao desativar)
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

-- ⭐ CORRIGIDO: para animação dos DOIS ao desativar abraço infinito
local function pararAbracoInfinito()
    ABRACO_LOOP = false
    ABRACO_EM_ESPERA = false
    ABRACO_ATIVO = false
    pararHugLoop()
    pararAnimacoes(LocalPlayer)
    local par = LOCKED_TARGET or encontrarPar()
    if par then pararAnimacoes(par) end
    LOCKED_TARGET = nil
end

task.spawn(function()
    while true do
        task.wait(1)
        if ABRACO_LOOP and ABRACO_ATIVO then
            local par = encontrarPar()
            if par and par.Character then
                local dist = distanciaEntre(LocalPlayer, par)
                if dist <= DISTANCIA_ABRACO then
                    LOCKED_TARGET = par
                    tocarAnimacao(LocalPlayer, ABRACO_IDS)
                    tocarAnimacao(par, ABRACO_IDS)
                    iniciarHugLoop()
                else
                    debugPrint("Par se afastou do abraço infinito, parando")
                    ABRACO_ATIVO = false
                    pararHugLoop()
                    pararAnimacoes(LocalPlayer)
                    pararAnimacoes(par)
                    mostrarHUD("Par muito longe! Abraço pausado.", 2, Color3.fromRGB(255, 80, 80))
                end
            else
                ABRACO_ATIVO = false
                pararHugLoop()
                pararAnimacoes(LocalPlayer)
            end
        end
    end
end)

-- ═══════════════════════════════════════════════════════════
-- 👑 HEADSIT (CORRIGIDO: HRP anchored + posição certa + sem teleporte)
-- ═══════════════════════════════════════════════════════════
local HEADSIT_ATIVO = false
local GRAVIDADE_ORIGINAL = nil
local CONEXAO_HEADSIT = nil
local CONEXAO_HEADSIT_DIST = nil

local function pararHeadsit()
    HEADSIT_ATIVO = false
    if CONEXAO_HEADSIT then
        CONEXAO_HEADSIT:Disconnect()
        CONEXAO_HEADSIT = nil
    end
    if CONEXAO_HEADSIT_DIST then
        CONEXAO_HEADSIT_DIST:Disconnect()
        CONEXAO_HEADSIT_DIST = nil
    end
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then hrp.Anchored = false end
    if GRAVIDADE_ORIGINAL then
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

    -- ⭐ Ancorar o HRP pra não cair/bugar
    local char = LocalPlayer.Character
    local hrpMeu = char and char:FindFirstChild("HumanoidRootPart")
    if hrpMeu then
        hrpMeu.Anchored = true
    end

    -- Detecta pulo pra cancelar
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.Jumping:Connect(function()
                if HEADSIT_ATIVO then
                    debugPrint("Pulou! Resetando gravidade e parando headsit...")
                    pararHeadsit()
                end
            end)
        end
    end

    -- ⭐ Loop de teleporte (Heartbeat, 30x/s) - sem teleporte
    if CONEXAO_HEADSIT then CONEXAO_HEADSIT:Disconnect() end
    CONEXAO_HEADSIT = RunService.Heartbeat:Connect(function()
        if not HEADSIT_ATIVO then return end
        local par2 = encontrarPar()
        if not par2 or not par2.Character then
            pararHeadsit()
            return
        end
        local headPar = par2.Character:FindFirstChild("Head")
        local hrpMeu2 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if headPar and hrpMeu2 then
            -- ⭐ Posição certa: HRP fica 1.6 studs acima da cabeça do par
            -- (o HRP do R6 é ~3 studs de altura, então 1.6 studs de offset fica em cima da cabeça)
            local alvo = CFrame.new(headPar.Position + Vector3.new(0, 1.6, 0), headPar.Position)
            -- Só atualiza se a distância for grande (evita teleporte)
            if (hrpMeu2.Position - alvo.Position).Magnitude > 0.5 then
                hrpMeu2.CFrame = alvo
            end
        end
    end)

    -- ⭐ Checagem de distância (a cada 0.5s)
    if CONEXAO_HEADSIT_DIST then CONEXAO_HEADSIT_DIST:Disconnect() end
    task.spawn(function()
        while HEADSIT_ATIVO do
            task.wait(0.5)
            if not HEADSIT_ATIVO then break end
            local par2 = encontrarPar()
            if not par2 or not par2.Character then
                pararHeadsit()
                break
            end
            local d = distanciaEntre(LocalPlayer, par2)
            if d > DISTANCIA_HEADSIT + 2 then
                debugPrint("Par se afastou do headsit, parando")
                pararHeadsit()
                break
            end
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
        pararHeadsit()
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
        FLOR_ATUAL_REMOTA = "sakura"
        iniciarSpawnFlores()
        mostrarHUD("Par equipou Rosa 🌸", 2)
    elseif acao == "flor_on_tulipa" then
        FLOR_ATUAL_REMOTA = "tulipa"
        iniciarSpawnFlores()
        mostrarHUD("Par equipou Tulipa 🌷", 2)
    elseif acao == "flor_off" then
        FLOR_ATUAL_REMOTA = nil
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
    debugPrint("Iniciando Hub V7.11...")
    local estadoInicial = lerEstadoRemoto()
    if estadoInicial then
        ultimoTimestampProcessado = estadoInicial.timestamp or 0
        if estadoInicial.chat and #estadoInicial.chat > 0 then
            ultimoChatProcessado = estadoInicial.chat[#estadoInicial.chat].ts or 0
        end
    end
    task.wait(1)
    if ESP_ATIVO then aplicarESPNoPar() end

    task.spawn(function()
        task.wait(1)
        criarTodasAsTools()
    end)

    LocalPlayer.CharacterAdded:Connect(function()
        task.wait(2)
        criarTodasAsTools()
        if HEADSIT_ATIVO then
            task.wait(1)
            iniciarHeadsit()
        end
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
