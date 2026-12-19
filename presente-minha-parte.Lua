--[[
    ═══════════════════════════════════════════════════════════
    💜 HUB DE CASAL - V5.3 FINAL 💜
    Executando como: galeraejr2 (Ultron)
    ═══════════════════════════════════════════════════════════
    NOVIDADES V5.3:
    - Timestamp em milissegundos (corrige chat/chuva de vez)
    - Abraço com puxão + limite de 6 studs
    - Rádio de "Abraço Infinito" no menu
    - Chuva cruzada garantida dos 2 lados
    ═══════════════════════════════════════════════════════════
]]

-- ═══════════════════════════════════════════════════════════
-- ⚙️ CONFIGURAÇÕES
-- ═══════════════════════════════════════════════════════════
local MODO_DEBUG = true
local MEU_NICK = "galeraejr2"
local NICK_PAR = "Luis_Alb22"

local BIN_ID = "6b25e03026847e55ce63adf4"
local API_KEY = "$2a$10$bq9SGXhVn3K/Ca8oarJXLups4zRcPNmVSH2cvIuUxfpZEVWhYPAj2"

local TEXTO_NO_AVATAR_PAR = "Par de Teste 💜"
local TEXTO_NO_MEU_AVATAR = "Ultron ❤"

local POLLING_LENTO = 15
local POLLING_NORMAL = 3
local POLLING_RAPIDO = 1

local DISTANCIA_ABRACO = 6 -- studs máximos para abraçar

-- ═══════════════════════════════════════════════════════════
-- SERVIÇOS
-- ═══════════════════════════════════════════════════════════
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local function debugPrint(...)
    if MODO_DEBUG then print("[DEBUG]", ...) end
end

-- ⭐ Função de timestamp em milissegundos (resolve o bug de empate!)
local function agoraMs()
    return os.time() * 1000 + math.floor((os.clock() % 1) * 1000)
end

debugPrint("Script V5.3 iniciado. LocalPlayer:", LocalPlayer.Name)

-- ═══════════════════════════════════════════════════════════
-- IDENTIDADE
-- ═══════════════════════════════════════════════════════════
local function souEu() return LocalPlayer.Name == MEU_NICK end
local function souPar() return LocalPlayer.Name == NICK_PAR end
local function souDoCasal() return souEu() or souPar() end

local function nickDoOutro()
    if souEu() then return NICK_PAR end
    if souPar() then return MEU_NICK end
    return nil
end

local function encontrarPar()
    local nick = nickDoOutro()
    if not nick then return nil end
    return Players:FindFirstChild(nick)
end

-- ═══════════════════════════════════════════════════════════
-- HTTP
-- ═══════════════════════════════════════════════════════════
local function httpGet(url, headers)
    local ok, res = pcall(function()
        return request({ Url = url, Method = "GET", Headers = headers or {} })
    end)
    if ok and res then return res.StatusCode, res.Body end
    debugPrint("HTTP GET falhou:", res)
    return nil, nil
end

local function httpPut(url, body, headers)
    local ok, res = pcall(function()
        return request({ Url = url, Method = "PUT", Headers = headers or {}, Body = body })
    end)
    if ok and res then return res.StatusCode, res.Body end
    debugPrint("HTTP PUT falhou:", res)
    return nil, nil
end

-- ═══════════════════════════════════════════════════════════
-- COMUNICAÇÃO VIA JSONBIN
-- ═══════════════════════════════════════════════════════════
local JSONBIN_URL = "https://api.jsonbin.io/v3/b/" .. BIN_ID

local function lerEstadoRemoto()
    local status, body = httpGet(JSONBIN_URL .. "/latest", {
        ["X-Access-Key"] = API_KEY,
        ["X-Bin-Meta"] = "false"
    })
    if status == 200 and body then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(body)
        end)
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
local function marcarAtividade()
    ULTIMA_ATIVIDADE = os.time()
end

local function enviarComando(acao, dadosExtras)
    debugPrint("Enviando comando via JSONBin:", acao)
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
    debugPrint("Enviando mensagem privada:", texto)
    marcarAtividade()
    local estado = lerEstadoRemoto() or { ultimoComando = "", timestamp = 0, remetente = "", chat = {} }
    if not estado.chat then estado.chat = {} end

    table.insert(estado.chat, {
        de = LocalPlayer.Name,
        texto = texto,
        ts = agoraMs()
    })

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
local function criarHighlight(alvo, corFill, corOutline)
    if not alvo or not alvo.Character then return nil end
    local antigo = alvo.Character:FindFirstChild("CasalHighlight")
    if antigo then antigo:Destroy() end
    local h = Instance.new("Highlight")
    h.Name = "CasalHighlight"
    h.Adornee = alvo.Character
    h.FillColor = corFill or Color3.fromRGB(255, 100, 200)
    h.FillTransparency = 0.7
    h.OutlineColor = corOutline or Color3.fromRGB(200, 100, 255)
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = alvo.Character
    return h
end

local function criarBillboard(alvo, texto)
    if not alvo or not alvo.Character then return nil end
    local head = alvo.Character:FindFirstChild("Head")
    if not head then return nil end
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
    return bb
end

-- ═══════════════════════════════════════════════════════════
-- TRILHA
-- ═══════════════════════════════════════════════════════════
local TRILHA_ATIVA = true

local function limparTrilha(alvo)
    if not alvo or not alvo.Character then return end
    for _, obj in ipairs(alvo.Character:GetDescendants()) do
        if obj.Name:find("CasalTrilha") or obj.Name:find("CasalBeam") then
            obj:Destroy()
        end
    end
end

local function criarTrailNoAvatar(alvo, cor)
    if not alvo or not alvo.Character then return false end
    local char = alvo.Character
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local rightFoot = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Leg")
    if not hrp or not rightFoot then return false end

    limparTrilha(alvo)

    local att1 = Instance.new("Attachment")
    att1.Name = "CasalTrilhaAtt1"
    att1.Position = Vector3.new(0, 0.5, 0)
    att1.Parent = hrp

    local att2 = Instance.new("Attachment")
    att2.Name = "CasalTrilhaAtt2"
    att2.Position = Vector3.new(0, 0, 0)
    att2.Parent = rightFoot

    local trail = Instance.new("Trail")
    trail.Name = "CasalTrilha"
    trail.Attachment0 = att1
    trail.Attachment1 = att2
    trail.Lifetime = 1.5
    trail.MinLength = 0.1
    trail.Color = ColorSequence.new(cor)
    trail.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.5, 0.5),
        NumberSequenceKeypoint.new(1, 1),
    })
    trail.WidthScale = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(1, 0),
    })
    trail.LightEmission = 1
    trail.FaceCamera = true
    trail.Enabled = true
    trail.Parent = char

    return true
end

local COR_ROSA = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 100, 200)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 180, 220)),
})
local COR_AZUL = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 150, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 200, 255)),
})
local COR_VERMELHO_PRETO = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 30, 30)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(180, 0, 0)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 0, 0)),
})

local function aplicarTrilhaNoPar()
    if not TRILHA_ATIVA then return end
    local par = encontrarPar()
    if not par or not par.Character then return end
    local corPar = souEu() and COR_ROSA or COR_AZUL
    local parTemTrilha = par.Character:FindFirstChild("CasalTrilha") ~= nil
    local euTenhoTrilha = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("CasalTrilha") ~= nil
    if parTemTrilha and euTenhoTrilha then corPar = COR_VERMELHO_PRETO end
    criarTrailNoAvatar(par, corPar)
end

local function aplicarTrilhaEmMim()
    if not TRILHA_ATIVA then return end
    if not LocalPlayer.Character then return end
    local corEu = souEu() and COR_AZUL or COR_ROSA
    local par = encontrarPar()
    local parTemTrilha = par and par.Character and par.Character:FindFirstChild("CasalTrilha") ~= nil
    if parTemTrilha then corEu = COR_VERMELHO_PRETO end
    criarTrailNoAvatar(LocalPlayer, corEu)
end

local function removerTrilhas()
    local par = encontrarPar()
    if par then limparTrilha(par) end
    limparTrilha(LocalPlayer)
end

-- ═══════════════════════════════════════════════════════════
-- CHUVA DE CORAÇÕES
-- ═══════════════════════════════════════════════════════════
local function criarChuvaNoAvatar(alvo, duracao)
    if not alvo then return end
    duracao = duracao or 8
    local tempoFim = os.time() + duracao
    local emojis = {"💜", "💖", "💕", "💗", "❤️", "💘"}

    task.spawn(function()
        while os.time() < tempoFim do
            -- Re-checa personagem toda iteração (se respawnar, continua)
            local char = alvo.Character
            local r = char and char:FindFirstChild("HumanoidRootPart")
            if r then
                local billboard = Instance.new("BillboardGui")
                billboard.Size = UDim2.new(0, 50, 0, 50)
                billboard.AlwaysOnTop = true
                billboard.Adornee = r

                local label = Instance.new("TextLabel")
                label.Size = UDim2.new(1, 0, 1, 0)
                label.BackgroundTransparency = 1
                label.Text = emojis[math.random(1, #emojis)]
                label.TextColor3 = Color3.fromRGB(255, 150, 220)
                label.Font = Enum.Font.GothamBold
                label.TextSize = math.random(30, 55)
                label.Parent = billboard

                billboard.Parent = r
                local offset = Vector3.new(math.random(-30, 30) / 10, math.random(0, 20) / 10, math.random(-30, 30) / 10)
                billboard.StudsOffset = offset

                local alvoOffset = offset + Vector3.new(math.random(-15, 15) / 10, math.random(40, 80) / 10, math.random(-15, 15) / 10)
                TweenService:Create(billboard, TweenInfo.new(2.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {StudsOffset = alvoOffset}):Play()

                task.delay(1.5, function()
                    pcall(function() TweenService:Create(label, TweenInfo.new(1), {TextTransparency = 1}):Play() end)
                end)
                task.delay(2.8, function()
                    if billboard and billboard.Parent then billboard:Destroy() end
                end)
            end
            task.wait(0.15)
        end
    end)
end

local function chuvaEmMim()
    criarChuvaNoAvatar(LocalPlayer, 8)
end

local function chuvaNoPar()
    local par = encontrarPar()
    if par then criarChuvaNoAvatar(par, 8) end
end

-- ═══════════════════════════════════════════════════════════
-- ⭐ ABRAÇO COM PUXÃO + LIMITE DE 6 STUDS + LOOP
-- ═══════════════════════════════════════════════════════════
local ABRACO_IDS = {
    "rbxassetid://283545583",
    "rbxassetid://225975820",
}

local ABRACO_INFINITO = false -- controlado pelo rádio
local ABRACO_ATIVO = false    -- se está abraçando agora

local function distanciaEntre(alvo1, alvo2)
    if not alvo1 or not alvo2 then return math.huge end
    local c1, c2 = alvo1.Character, alvo2.Character
    if not c1 or not c2 then return math.huge end
    local r1 = c1:FindFirstChild("HumanoidRootPart")
    local r2 = c2:FindFirstChild("HumanoidRootPart")
    if not r1 or not r2 then return math.huge end
    return (r1.Position - r2.Position).Magnitude
end

local function tocarAnimacaoAbraco(alvo, paraDeLoopar)
    alvo = alvo or LocalPlayer
    local char = alvo.Character
    if not char then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)

    ABRACO_ATIVO = true

    for _, id in ipairs(ABRACO_IDS) do
        pcall(function()
            local anim = Instance.new("Animation")
            anim.AnimationId = id
            local track = animator:LoadAnimation(anim)
            track.Looped = true
            track:Play()
        end)
    end

    -- ⭐ Puxa o par pra perto (se estiver longe e <= 6 studs)
    if alvo == LocalPlayer then
        local par = encontrarPar()
        if par and par.Character and LocalPlayer.Character then
            local dist = distanciaEntre(LocalPlayer, par)
            if dist > DISTANCIA_ABRACO then
                mostrarHUD("Muito longe para abraçar! (máx " .. DISTANCIA_ABRACO .. " studs)", 2, Color3.fromRGB(255, 80, 80))
                return
            end
            -- Puxa o par (teleporte suave até ficar a ~2 studs de você)
            local hrpMeu = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local hrpPar = par.Character:FindFirstChild("HumanoidRootPart")
            if hrpMeu and hrpPar then
                local direcao = (hrpMeu.Position - hrpPar.Position)
                if direcao.Magnitude > 2 then
                    direcao = direcao.Unit
                    local alvoPos = hrpMeu.Position - direcao * 2.5
                    -- Tween suave da posição do HRP do par
                    local tween = TweenService:Create(hrpPar, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        CFrame = CFrame.new(alvoPos, hrpMeu.Position)
                    })
                    tween:Play()
                end
            end
        end
    end

    -- Se não for loop infinito, para depois de 4s
    if not paraDeLoopar and not ABRACO_INFINITO then
        task.delay(4, function()
            if char and char.Parent then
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
            ABRACO_ATIVO = false
        end)
    end
end

-- Loop do abraço infinito
task.spawn(function()
    while true do
        task.wait(1)
        if ABRACO_INFINITO and ABRACO_ATIVO then
            local par = encontrarPar()
            if par and par.Character then
                local dist = distanciaEntre(LocalPlayer, par)
                if dist <= DISTANCIA_ABRACO then
                    tocarAnimacaoAbraco(LocalPlayer, true)
                    -- Puxa o par de novo (pra manter perto)
                    local hrpMeu = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    local hrpPar = par.Character:FindFirstChild("HumanoidRootPart")
                    if hrpMeu and hrpPar and dist > 2 then
                        local direcao = (hrpMeu.Position - hrpPar.Position).Unit
                        local alvoPos = hrpMeu.Position - direcao * 2.5
                        pcall(function()
                            local tween = TweenService:Create(hrpPar, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                                CFrame = CFrame.new(alvoPos, hrpMeu.Position)
                            })
                            tween:Play()
                        end)
                    end
                else
                    mostrarHUD("Par muito longe do abraço! (" .. math.floor(dist) .. " studs)", 1, Color3.fromRGB(255, 80, 80))
                end
            end
        end
    end
end)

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
-- ESP
-- ═══════════════════════════════════════════════════════════
local function aplicarESPNoPar()
    local par = encontrarPar()
    if not par or not par.Character then return end
    local texto = souEu() and TEXTO_NO_AVATAR_PAR or TEXTO_NO_MEU_AVATAR
    criarHighlight(par)
    criarBillboard(par, texto)
    if TRILHA_ATIVA then
        aplicarTrilhaNoPar()
        aplicarTrilhaEmMim()
    end
end

local function removerESPDoPar()
    local par = encontrarPar()
    if not par or not par.Character then return end
    local c = par.Character
    local h = c:FindFirstChild("CasalHighlight")
    if h then h:Destroy() end
    local head = c:FindFirstChild("Head")
    if head then
        local bb = head:FindFirstChild("CasalBillboard")
        if bb then bb:Destroy() end
    end
    removerTrilhas()
end

local function monitorarPar(par)
    if not par then return end
    par.CharacterAdded:Connect(function(char)
        task.wait(1)
        if ESP_ATIVO then aplicarESPNoPar() end
    end)
end

-- ═══════════════════════════════════════════════════════════
-- PRESENTE VISUAL (mantido do V5.2)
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

    local fundo = Instance.new("Frame")
    fundo.Size = UDim2.new(1, 0, 1, 0)
    fundo.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
    fundo.BackgroundTransparency = 0.25
    fundo.BorderSizePixel = 0
    fundo.Parent = ScreenGui

    local titulo = Instance.new("TextLabel")
    titulo.Size = UDim2.new(1, 0, 0, 70)
    titulo.Position = UDim2.new(0, 0, 0.08, 0)
    titulo.BackgroundTransparency = 1
    titulo.Text = "💜 Kyra, isso é pra você 💜"
    titulo.TextColor3 = Color3.fromRGB(255, 180, 220)
    titulo.TextStrokeTransparency = 0.4
    titulo.TextStrokeColor3 = Color3.fromRGB(120, 0, 90)
    titulo.Font = Enum.Font.GothamBold
    titulo.TextSize = 30
    titulo.Parent = ScreenGui

    local subtitulo = Instance.new("TextLabel")
    subtitulo.Size = UDim2.new(1, 0, 0, 40)
    subtitulo.Position = UDim2.new(0, 0, 0.16, 0)
    subtitulo.BackgroundTransparency = 1
    subtitulo.Text = "Do seu Ultron 💙"
    subtitulo.TextColor3 = Color3.fromRGB(160, 200, 255)
    subtitulo.TextStrokeTransparency = 0.5
    subtitulo.Font = Enum.Font.GothamMedium
    subtitulo.TextSize = 20
    subtitulo.Parent = ScreenGui

    local coracao = Instance.new("TextLabel")
    coracao.Size = UDim2.new(0, 200, 0, 200)
    coracao.Position = UDim2.new(0.5, -100, 0.30, -100)
    coracao.BackgroundTransparency = 1
    coracao.Text = "❤️"
    coracao.TextColor3 = Color3.fromRGB(255, 50, 100)
    coracao.Font = Enum.Font.GothamBold
    coracao.TextSize = 140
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
    msgContainer.BackgroundTransparency = 0.35
    msgContainer.Parent = ScreenGui
    local cantoMsg = Instance.new("UICorner", msgContainer); cantoMsg.CornerRadius = UDim.new(0, 14)
    local strokeMsg = Instance.new("UIStroke", msgContainer); strokeMsg.Color = Color3.fromRGB(255, 100, 200); strokeMsg.Thickness = 1.5; strokeMsg.Transparency = 0.4

    local mensagem = Instance.new("TextLabel")
    mensagem.Size = UDim2.new(0.85, 0, 1, 0)
    mensagem.Position = UDim2.new(0.075, 0, 0, 0)
    mensagem.BackgroundTransparency = 1
    mensagem.Text = mensagens[indiceAtual]
    mensagem.TextColor3 = Color3.fromRGB(255, 230, 245)
    mensagem.TextStrokeTransparency = 0.6
    mensagem.Font = Enum.Font.GothamMedium
    mensagem.TextSize = 18
    mensagem.TextWrapped = true
    mensagem.Parent = msgContainer

    local indicador = Instance.new("Frame")
    indicador.Size = UDim2.new(0, 120, 0, 20)
    indicador.Position = UDim2.new(0.5, -60, 1, 6)
    indicador.BackgroundTransparency = 1
    indicador.Parent = msgContainer

    local bolinhas = {}
    for i = 1, #mensagens do
        local bolinha = Instance.new("Frame")
        bolinha.Size = UDim2.new(0, 8, 0, 8)
        bolinha.Position = UDim2.new(0, (i - 1) * 18, 0.5, -4)
        bolinha.BackgroundColor3 = (i == 1) and Color3.fromRGB(255, 100, 200) or Color3.fromRGB(100, 50, 90)
        bolinha.BorderSizePixel = 0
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
        obrigado.Font = Enum.Font.GothamBold
        obrigado.TextSize = 48
        obrigado.TextTransparency = 1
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
            debugPrint("Botão:", texto)
            marcarAtividade()
            callback()
        end)
    end

    -- ⭐ NOVO: botão de rádio (checkbox) para abraço infinito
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
        if ESP_ATIVO then
            aplicarESPNoPar()
            mostrarHUD("ESP ATIVADO 💗", 2)
            enviarComando("esp_on")
        else
            removerESPDoPar()
            mostrarHUD("ESP DESATIVADO", 2)
            enviarComando("esp_off")
        end
    end)

    criarBotaoMenu("💕 Chuva no PAR", function()
        chuvaNoPar()           -- local
        enviarComando("chuva_no_par") -- pro outro
        mostrarHUD("Chuva no par! 💕", 2)
    end)

    criarBotaoMenu("💝 Chuva em MIM", function()
        chuvaEmMim()           -- local
        enviarComando("chuva_em_mim")  -- pro outro
        mostrarHUD("Chuva em mim! 💝", 2)
    end)

    criarBotaoMenu("🤗 Abraço", function()
        tocarAnimacaoAbraco(LocalPlayer)
        enviarComando("abraco")
        mostrarHUD("Abraço enviado! 🤗", 2)
    end)

    -- ⭐ NOVO: botão de rádio para abraço infinito
    criarBotaoRadio("♾️ Abraço Infinito (Loop)", function(marcado)
        ABRACO_INFINITO = marcado
        if marcado then
            tocarAnimacaoAbraco(LocalPlayer, true)
            mostrarHUD("Abraço infinito ATIVADO ♾️", 2)
            enviarComando("abraco_loop_on")
        else
            ABRACO_ATIVO = false
            mostrarHUD("Abraço infinito DESATIVADO", 2)
            enviarComando("abraco_loop_off")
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
    elseif acao == "chuva_no_par" then
        local par = encontrarPar()
        if par and par.Character then criarChuvaNoAvatar(par, 8) end
        mostrarHUD("Chuva no par recebida 💕", 2)
    elseif acao == "chuva_em_mim" then
        local par = encontrarPar()
        if par and par.Character then criarChuvaNoAvatar(par, 8) end
        mostrarHUD("Chuva enviada pelo par 💝", 2)
    elseif acao == "abraco" then
        local par = encontrarPar()
        if par and par.Character then
            local dist = distanciaEntre(LocalPlayer, par)
            if dist <= DISTANCIA_ABRACO then
                tocarAnimacaoAbraco(par)
                mostrarHUD("Abraço recebido 🤗", 2)
            else
                mostrarHUD("Par muito longe pro abraço! (" .. math.floor(dist) .. " studs)", 2, Color3.fromRGB(255, 80, 80))
            end
        end
    elseif acao == "abraco_loop_on" then
        ABRACO_INFINITO = true
        tocarAnimacaoAbraco(LocalPlayer, true)
        mostrarHUD("Abraço infinito do par ativado ♾️", 2)
    elseif acao == "abraco_loop_off" then
        ABRACO_INFINITO = false
        ABRACO_ATIVO = false
        mostrarHUD("Abraço infinito desativado", 2)
    end
end

-- ═══════════════════════════════════════════════════════════
-- POLLING INTELIGENTE
-- ═══════════════════════════════════════════════════════════
local function iniciarPolling()
    task.spawn(function()
        task.wait(2)
        debugPrint("Polling inteligente iniciado")

        while true do
            local agora = os.time()
            local tempoDesdeAtividade = agora - ULTIMA_ATIVIDADE
            local intervalo

            if tempoDesdeAtividade < 15 then
                intervalo = POLLING_RAPIDO
            elseif tempoDesdeAtividade < 60 then
                intervalo = POLLING_NORMAL
            else
                intervalo = POLLING_LENTO
            end

            if not encontrarPar() then
                intervalo = 30
            end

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
    debugPrint("Iniciando Hub V5.3...")
    local estadoInicial = lerEstadoRemoto()
    if estadoInicial then
        ultimoTimestampProcessado = estadoInicial.timestamp or 0
        if estadoInicial.chat and #estadoInicial.chat > 0 then
            ultimoChatProcessado = estadoInicial.chat[#estadoInicial.chat].ts or 0
        end
    end

    task.wait(1)
    if ESP_ATIVO then aplicarESPNoPar() end

    local par = encontrarPar()
    if par then monitorarPar(par) end

    Players.PlayerAdded:Connect(function(p)
        if p.Name == nickDoOutro() then
            task.wait(1)
            monitorarPar(p)
            if ESP_ATIVO then aplicarESPNoPar() end
            mostrarHUD("Seu par entrou no servidor 💜", 3)
        end
    end)

    Players.PlayerRemoving:Connect(function(p)
        if p.Name == nickDoOutro() then mostrarHUD("Seu par saiu do servidor 😢", 3) end
    end)

    iniciarPolling()
    debugPrint("Hub V5.3 pronto!")
end

if souDoCasal() then
    criarHub()
    iniciarHub()
else
    abrirPresente()
end
