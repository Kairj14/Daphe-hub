-- daphne hub
-- by Kai
-- UI principal: WindUI incorporado no fim do arquivo. CreateWindow é a reserva local.

local function RunDaphne(BuildWindUI)
local genv = getgenv and getgenv() or _G

-- ==================== AVISO: SCRIPT JÁ EXECUTADO ====================
local AlreadyMsg = {
    en = "The script is already running!",
    pt = "O script já está executado!",
    es = "¡El script ya se está ejecutando!",
    ru = "Скрипт уже запущен!",
}

local function PeekLang()
    local lang = "en"
    pcall(function()
        if isfile and readfile and isfile("daphne_hub_config.json") then
            local d = game:GetService("HttpService"):JSONDecode(readfile("daphne_hub_config.json"))
            if type(d) == "table" and type(d.lang) == "string" and AlreadyMsg[d.lang] then lang = d.lang end
        end
    end)
    return lang
end

local function ShowAlreadyRunning()
    task.spawn(function()
        pcall(function()
            local TweenService = game:GetService("TweenService")
            local CoreGui = game:GetService("CoreGui")
            local LP = game:GetService("Players").LocalPlayer

            local old = CoreGui:FindFirstChild("DaphneAlreadyRunning")
            if old then old:Destroy() end

            local gui = Instance.new("ScreenGui")
            gui.Name = "DaphneAlreadyRunning"
            gui.ResetOnSpawn = false
            gui.DisplayOrder = 999
            gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            pcall(function() gui.Parent = CoreGui end)
            if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

            local frame = Instance.new("Frame")
            frame.AnchorPoint = Vector2.new(1, 1)
            frame.Size = UDim2.fromOffset(290, 60)
            frame.Position = UDim2.new(1, 320, 1, -20)
            frame.BackgroundColor3 = Color3.fromRGB(24, 18, 36)
            frame.BorderSizePixel = 0
            frame.Parent = gui

            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 10)
            corner.Parent = frame

            local stroke = Instance.new("UIStroke")
            stroke.Color = Color3.fromRGB(180, 100, 255)
            stroke.Thickness = 1.2
            stroke.Parent = frame

            local title = Instance.new("TextLabel")
            title.BackgroundTransparency = 1
            title.Position = UDim2.fromOffset(14, 8)
            title.Size = UDim2.new(1, -28, 0, 20)
            title.Font = Enum.Font.GothamBold
            title.TextSize = 15
            title.TextXAlignment = Enum.TextXAlignment.Left
            title.TextColor3 = Color3.fromRGB(240, 230, 255)
            title.Text = "daphne hub"
            title.Parent = frame

            local msg = Instance.new("TextLabel")
            msg.BackgroundTransparency = 1
            msg.Position = UDim2.fromOffset(14, 30)
            msg.Size = UDim2.new(1, -28, 0, 20)
            msg.Font = Enum.Font.Gotham
            msg.TextSize = 13
            msg.TextXAlignment = Enum.TextXAlignment.Left
            msg.TextColor3 = Color3.fromRGB(180, 160, 210)
            msg.Text = AlreadyMsg[PeekLang()] or AlreadyMsg.en
            msg.Parent = frame

            TweenService:Create(frame, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                { Position = UDim2.new(1, -20, 1, -20) }):Play()
            task.wait(3.5)
            local t = TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
                { Position = UDim2.new(1, 320, 1, -20) })
            t:Play()
            t.Completed:Wait()
            gui:Destroy()
        end)
    end)
end

if genv._DaphneHubLoaded then
    ShowAlreadyRunning()
    return
end
genv._DaphneHubLoaded = true
local cleanupOnError
local ok, err = pcall(function()

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local LocalPlayer = Players.LocalPlayer
assert(LocalPlayer, "LocalPlayer indisponível. Abra o hub após entrar no jogo.")

local function Mount(gui)
    pcall(function() gui.Parent = CoreGui end)
    if not gui.Parent then
        gui.Parent = assert(LocalPlayer:WaitForChild("PlayerGui", 10), "PlayerGui indisponível")
    end
end
local Active, Connections, MinimizerGui, MinimizerBtnObj, MinimizerOutline = true, {}, nil, nil, nil
local ShuttingDown = false
local Cleanups = {}

local function Track(conn)
    if conn then table.insert(Connections, conn) end
    return conn
end

local function OnShutdown(fn) table.insert(Cleanups, fn) end

local function ShutdownEverything()
    if ShuttingDown then return end
    ShuttingDown, Active = true, false
    for _, conn in ipairs(Connections) do pcall(function() conn:Disconnect() end) end
    for i = #Cleanups, 1, -1 do pcall(Cleanups[i]) end
    table.clear(Connections)
    table.clear(Cleanups)
    if MinimizerGui then pcall(function() MinimizerGui:Destroy() end) end
    MinimizerGui, MinimizerBtnObj, MinimizerOutline = nil, nil, nil
    genv._DaphneHubLoaded = false
end
cleanupOnError = ShutdownEverything

math.randomseed(math.floor(os.clock() * 1000000) + os.time())

-- ==================== CONFIGURAÇÕES AJUSTÁVEIS ====================
local BG_TRANSPARENCY      = 0
local ELEMENT_TRANSPARENCY = 0.62   -- toggles/opções (maior = mais transparente)
local CARD_TRANSPARENCY    = 0.5    -- cartões personalizados

local SPECIAL_USER_ID = 10702584664
local IsSpecial = LocalPlayer.UserId == SPECIAL_USER_ID

-- ==================== IMAGENS (com cache em disco) ====================
local function ConvertGitHubUrl(url)
    if url:find("github.com", 1, true) and not url:find("raw.githubusercontent.com", 1, true) then
        local r = url:gsub("github%.com", "raw.githubusercontent.com")
        r = r:gsub("/blob/", "/")
        return r
    end
    return url
end

local function UrlHash(s)
    local h = 5381
    for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
    return string.format("%08x", h)
end

local ImageCache = {}

-- Um nome novo em main não invalida o endereço da versão já verificada.
local ImageRevision = "636f67f49dcb0d6d7439200010b3e34b32eaaad2"
local function ValidJPEG(data)
    return type(data) == "string" and #data > 32 and data:sub(1, 3) == "\255\216\255"
        and data:find("\255\217", 4, true) ~= nil
end

local function LoadImage(url, filename)
    if ImageCache[filename] then return ImageCache[filename] end
    if not (writefile and getcustomasset) then return nil end
    local cname = "dh_" .. UrlHash(url) .. "_" .. filename
    local function register()
        local okAsset, asset = pcall(getcustomasset, cname)
        if okAsset and type(asset) == "string" and asset ~= "" then
            ImageCache[filename] = asset
            return asset
        end
    end
    if readfile then
        local okRead, bytes = pcall(function()
            if not isfile or isfile(cname) then return readfile(cname) end
        end)
        if okRead and ValidJPEG(bytes) then
            local asset = register()
            if asset then return asset end
        end
    end
    local primary = ConvertGitHubUrl(url)
    local backup = primary:gsub("/main/", "/" .. ImageRevision .. "/", 1)
    local reason
    for _, source in ipairs({primary, backup}) do
        if not Active then return nil end
        local okGet, data = pcall(function() return game:HttpGet(source) end)
        if not Active then return nil end
        if okGet and ValidJPEG(data) then
            local written, errWrite = pcall(writefile, cname, data)
            if not written then reason = errWrite; break end
            local asset = register()
            if asset then return asset end
            reason = "getcustomasset"
            break
        end
        reason = okGet and "resposta JPEG inválida" or data
    end
    warn("[daphne hub] Imagem indisponível", filename, reason)
    return nil
end

-- A Rem usa o mesmo JPEG no fundo e no botão.
local ThemesData = {
    Daphne = {
        Wallpaper = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/daphne_bg.jpg",
        WallpaperFile = "daphne_bg.jpg",
        Button = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/daphne_btn.jpg",
        ButtonFile = "daphne_btn.jpg",
        BorderColor = Color3.fromRGB(180, 100, 255),
        Accent = Color3.fromRGB(180, 100, 255)
    },
    Echidna = {
        Wallpaper = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/echidna_bg.jpg",
        WallpaperFile = "echidna_bg.jpg",
        Button = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/echidna_btn.jpg",
        ButtonFile = "echidna_btn.jpg",
        BorderColor = Color3.fromRGB(0, 0, 0),
        Accent = Color3.fromRGB(200, 200, 218)
    },
    Rem = {
        Wallpaper = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/rem.jpeg",
        WallpaperFile = "rem.jpeg",
        Button = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/rem.jpeg",
        ButtonFile = "rem.jpeg",
        BorderColor = Color3.fromRGB(50, 150, 255),
        Accent = Color3.fromRGB(70, 140, 255)
    },
    ["Emília"] = {
        Wallpaper = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/emilia_bg.jpg",
        WallpaperFile = "emilia_bg.jpg",
        Button = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/emilia_btn.jpg",
        ButtonFile = "emilia_btn.jpg",
        BorderColor = Color3.fromRGB(255, 255, 255),
        Accent = Color3.fromRGB(175, 220, 255)
    },
    Shaula = {
        Wallpaper = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/shaula_bg.jpg",
        WallpaperFile = "shaula_bg.jpg",
        Button = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/shaula_btn.jpg",
        ButtonFile = "shaula_btn.jpg",
        BorderColor = Color3.fromRGB(120, 70, 40),
        Accent = Color3.fromRGB(215, 150, 90)
    },
    Beatrice = {
        Wallpaper = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/beatrice_bg.jpg",
        WallpaperFile = "beatrice_bg.jpg",
        Button = "https://raw.githubusercontent.com/Kairj14/Imagens-projeto-daphne-hub/main/beatrice_btn.jpg",
        ButtonFile = "beatrice_btn.jpg",
        BorderColor = Color3.fromRGB(255, 220, 0),
        Accent = Color3.fromRGB(255, 215, 70)
    }
}

local ThemeOrder = {"Daphne", "Echidna", "Rem", "Emília", "Shaula", "Beatrice"}

local SpecialThemes = {
    Especial = {
        Wallpaper = "https://github.com/Kairj14/Imagens-projeto-daphne-hub/blob/main/Screenshot_20261006_194907_Gallery.jpg",
        WallpaperFile = "especial_bg.jpg",
        Button = "https://github.com/Kairj14/Imagens-projeto-daphne-hub/blob/main/Screenshot_20261006_194907_Gallery.jpg",
        ButtonFile = "especial_bg.jpg",
        BorderColor = Color3.fromRGB(255, 255, 255),
        Accent = Color3.fromRGB(235, 235, 245)
    },
    ["Tema 2"] = {
        Wallpaper = "https://github.com/Kairj14/Imagens-projeto-daphne-hub/blob/main/Screenshot_20261006_195018_Instagram.jpg",
        WallpaperFile = "tema2_bg.jpg",
        Button = "https://github.com/Kairj14/Imagens-projeto-daphne-hub/blob/main/Screenshot_20261006_195018_Instagram.jpg",
        ButtonFile = "tema2_bg.jpg",
        BorderColor = Color3.fromRGB(255, 255, 255),
        Accent = Color3.fromRGB(235, 235, 245)
    },
    ["Tema 3"] = {
        Wallpaper = "https://github.com/Kairj14/Imagens-projeto-daphne-hub/blob/main/Screenshot_20261006_195122_Instagram.jpg",
        WallpaperFile = "tema3_bg.jpg",
        Button = "https://github.com/Kairj14/Imagens-projeto-daphne-hub/blob/main/Screenshot_20261006_195122_Instagram.jpg",
        ButtonFile = "tema3_bg.jpg",
        BorderColor = Color3.fromRGB(255, 255, 255),
        Accent = Color3.fromRGB(235, 235, 245)
    }
}
local SpecialOrder = {"Especial", "Tema 2", "Tema 3"}

local ActiveThemes = IsSpecial and SpecialThemes or ThemesData
local ActiveOrder = IsSpecial and SpecialOrder or ThemeOrder
local DefaultThemeName = IsSpecial and "Especial" or "Daphne"

local function IndexOf(list, value)
    for i, v in ipairs(list) do
        if v == value then return i end
    end
    return nil
end

-- ==================== IDIOMAS ====================
local LangOrder = { "en", "pt", "es", "ru" }
local LangNames = { en = "English", pt = "Português (Brasil)", es = "Español", ru = "Русский" }

-- ==================== SALVAMENTO AUTOMÁTICO ====================
local CONFIG_FILE = "daphne_hub_config.json"

local Defaults = {
    ESPBox = false,
    ESPName = false,
    ESPDistance = false,
    ESPDistUnit = "Studs",
    ESPArrow = false,
    ESPOutline = false,
    ESPOutlineThin = 55,
    Fullbright = false,
    AntiSit = true,
    AutoRejoin = false,
    Noclip = false,
    CamNoclip = false,
}

local Settings = {}
for k, v in pairs(Defaults) do Settings[k] = v end

local Config = { theme = nil, lang = "en", lastQuote = nil, lastQuotes = {} }

local function LoadConfig()
    if not (isfile and readfile) then return end
    pcall(function()
        if not isfile(CONFIG_FILE) then return end
        local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
        if type(data) ~= "table" then return end
        if type(data.theme) == "string" and ActiveThemes[data.theme] then Config.theme = data.theme end
        if type(data.lang) == "string" and LangNames[data.lang] then Config.lang = data.lang end
        if type(data.lastQuote) == "string" then Config.lastQuote = data.lastQuote end
        if type(data.lastQuotes) == "table" then
            for k, v in pairs(data.lastQuotes) do
                if type(k) == "string" and type(v) == "string" then Config.lastQuotes[k] = v end
            end
        end
        if type(data.options) == "table" then
            for k, def in pairs(Defaults) do
                local v = data.options[k]
                if type(v) == type(def) then Settings[k] = v end
            end
        end
    end)
    if Settings.ESPDistUnit == "Metros" then Settings.ESPDistUnit = "Meters" end
    if Settings.ESPDistUnit ~= "Studs" and Settings.ESPDistUnit ~= "Meters" then
        Settings.ESPDistUnit = "Studs"
    end
    Settings.ESPOutlineThin = math.clamp(math.floor(Settings.ESPOutlineThin), 0, 90)
    Settings.Noclip = false
    Settings.CamNoclip = false
end

LoadConfig()

local SaveQueued = false
local function FlushConfig()
    if not SaveQueued then return end
    SaveQueued = false
    local saved, problem = pcall(function()
        writefile(CONFIG_FILE, HttpService:JSONEncode({
            theme = Config.theme,
            lang = Config.lang,
            lastQuote = Config.lastQuote,
            lastQuotes = Config.lastQuotes,
            options = Settings,
        }))
    end)
    if not saved then warn("[daphne hub] Falha ao salvar configurações", problem) end
end
local function SaveConfig()
    if not Active or SaveQueued or not writefile then return end
    SaveQueued = true
    task.delay(0.6, FlushConfig)
end
OnShutdown(FlushConfig)

local StartThemeName = Config.theme or DefaultThemeName
Config.theme = StartThemeName

-- ==================== TRADUÇÕES ====================
local Strings = {
    en = {
        tab_info = "Information", tab_main = "Main", tab_esp = "ESP", tab_misc = "Misc",
        tab_config = "Settings", tab_themes = "Themes",
        sec_move = "Movement", sec_tp = "Teleport to player",
        parkour_miss = "No surface under the cursor. Aim at a visible platform.",
        parkour_t = "Get Parkour tool",
        parkour_d = "Prioritizes the most jumps, even on a longer route. Tap a destination. Unequip to stop.",
        parkour_ready = "More jumps first, even if it takes longer. Tap a destination.",
        parkour_surface = "Choose a walkable surface.",
        parkour_none = "No connected route found. Check the next landing.",
        parkour_wait = "Wait for your character to spawn.",
        tp_search = "Search name or @username",
        tp_no_match = "No matching players",
        noclip_t = "Noclip", noclip_d = "Walk through walls and objects.",
        camnoclip_t = "Cam Noclip", camnoclip_d = "The camera passes through walls instead of zooming in.",
        tp_select = "Select a player", tp_button = "Teleport", tp_none = "No other players",
        n_tp_ok = "Teleported to %s.", n_tp_fail = "Player not found or has no character.",
        n_tp_none = "Select a player first.",
        esp_box_t = "ESP Box", esp_box_d = "Box around the player, fitted to the avatar size.",
        esp_name_t = "ESP Name", esp_name_d = "Player name above the head.",
        esp_dist_t = "ESP Distance", esp_dist_d = "Distance to the player.",
        esp_unit_t = "Distance unit",
        esp_arrow_t = "ESP Arrow", esp_arrow_d = "RGB arrow above the head; the closer, the faster the RGB.",
        esp_out_t = "ESP Outline", esp_out_d = "Thin outline that follows the avatar shape.",
        esp_thin_t = "Outline thinness", esp_thin_d = "Higher = subtler, thinner outline.",
        fb_t = "Fullbright", fb_d = "Night vision: removes darkness and fog.",
        antisit_t = "Anti-Sit", antisit_d = "Prevents your character from sitting on seats.",
        rejoin_t = "Auto Rejoin", rejoin_d = "Reconnects you to the server automatically if your connection drops.",
        n_rejoin = "Connection lost. Trying to rejoin...",
        themes_p_c = "Tap a bar to apply the theme. The circle shows the minimize button.",
        n_theme_t = "Theme changed", n_theme_c = "Theme updated to: %s",
        n_partial_t = "Theme partially applied",
        n_partial_c = "Could not load all images for %s.",
        cfg_p_t = "Auto-save",
        cfg_p_c = "All options (ESP, Misc, theme and language) are saved automatically and restored when you run the script again.",
        cfg_reset_t = "Restore defaults",
        cfg_reset_d = "Resets every option to default (Anti-Sit on) and the default theme.",
        n_cfg_t = "Settings", n_cfg_c = "Options restored to default.",
        lang_sec = "Language",
        dlg1_t = "Close daphne hub", dlg1_c = "Are you sure you want to delete the hub?",
        dlg_no = "No", dlg_yes = "Yes",
        dlg2_t = "Final confirmation",
        dlg2_c = "This will delete EVERYTHING and disable all features. Are you absolutely sure?",
        dlg_yes2 = "Yes, delete",
        info_p_t = "How it works",
        info_p_c = "This script automatically saves your theme, options and language. When you run it again, everything is restored.",
        info_players = "Players in server",
    },
    pt = {
        tab_info = "Informações", tab_main = "Principal", tab_esp = "ESP", tab_misc = "Diversos",
        tab_config = "Configurações", tab_themes = "Temas",
        sec_move = "Movimento", sec_tp = "Teleportar até jogador",
        parkour_miss = "O toque não atingiu uma superfície. Toque numa plataforma visível.",
        parkour_t = "Pegar ferramenta de parkour",
        parkour_d = "Prioridade máxima para a rota com mais pulos, mesmo que demore mais. Toque no destino e desequipe para parar.",
        parkour_ready = "Mais pulos têm prioridade, mesmo que demore mais. Toque no destino.",
        parkour_surface = "Escolha uma superfície onde dê para pisar.",
        parkour_none = "Não encontrei uma rota entre os apoios disponíveis.",
        parkour_wait = "Aguarde seu personagem aparecer.",
        tp_search = "Buscar nome ou @usuário",
        tp_no_match = "Nenhum jogador encontrado",
        noclip_t = "Noclip", noclip_d = "Atravesse paredes e objetos.",
        camnoclip_t = "Cam Noclip", camnoclip_d = "A câmera atravessa as paredes em vez de aproximar.",
        tp_select = "Selecione um jogador", tp_button = "Teleportar", tp_none = "Nenhum outro jogador",
        n_tp_ok = "Teleportado para %s.", n_tp_fail = "Jogador não encontrado ou sem personagem.",
        n_tp_none = "Selecione um jogador primeiro.",
        esp_box_t = "ESP Caixa", esp_box_d = "Caixa ao redor do jogador, ajustada ao tamanho do avatar.",
        esp_name_t = "ESP Nome", esp_name_d = "Nome do jogador acima da cabeça.",
        esp_dist_t = "ESP Distância", esp_dist_d = "Distância até o jogador.",
        esp_unit_t = "Unidade da distância",
        esp_arrow_t = "ESP Seta", esp_arrow_d = "Seta RGB acima da cabeça; quanto mais perto, mais rápido o RGB.",
        esp_out_t = "ESP Contorno", esp_out_d = "Contorno fino que segue o formato do avatar.",
        esp_thin_t = "Finura do contorno", esp_thin_d = "Maior = contorno mais sutil e fino.",
        fb_t = "Fullbright", fb_d = "Visão noturna: remove a escuridão e a neblina.",
        antisit_t = "Anti-Sit", antisit_d = "Impede que o seu personagem sente em assentos.",
        rejoin_t = "Auto Rejoin", rejoin_d = "Reconecta você ao servidor automaticamente se a sua internet cair.",
        n_rejoin = "Conexão perdida. Tentando reconectar...",
        themes_p_c = "Toque em uma barra para aplicar o tema. A bolinha mostra o botão de minimizar.",
        n_theme_t = "Tema alterado", n_theme_c = "Tema atualizado para: %s",
        n_partial_t = "Tema parcialmente aplicado",
        n_partial_c = "Não foi possível carregar todas as imagens de %s.",
        cfg_p_t = "Salvamento automático",
        cfg_p_c = "Todas as opções (ESP, Misc, tema e idioma) são salvas automaticamente e restauradas ao executar de novo.",
        cfg_reset_t = "Restaurar padrões",
        cfg_reset_d = "Volta todas as opções ao padrão (Anti-Sit ligado) e o tema padrão.",
        n_cfg_t = "Configurações", n_cfg_c = "Opções restauradas para o padrão.",
        lang_sec = "Idioma",
        dlg1_t = "Fechar daphne hub", dlg1_c = "Tem certeza que deseja apagar o hub?",
        dlg_no = "Não", dlg_yes = "Sim",
        dlg2_t = "Confirmação final",
        dlg2_c = "Isso vai apagar TUDO e desativar todas as funções. Tem certeza absoluta?",
        dlg_yes2 = "Sim, apagar",
        info_p_t = "Como funciona",
        info_p_c = "Este script salva automaticamente o seu tema, opções e idioma. Ao executar de novo, tudo é restaurado.",
        info_players = "Jogadores no servidor",
    },
    es = {
        tab_info = "Información", tab_main = "Principal", tab_esp = "ESP", tab_misc = "Varios",
        tab_config = "Ajustes", tab_themes = "Temas",
        sec_move = "Movimiento", sec_tp = "Teletransportar a un jugador",
        parkour_miss = "No se detectó una superficie. Toca una plataforma visible.",
        parkour_t = "Obtener herramienta de parkour",
        parkour_d = "Prioriza la ruta con más saltos, aunque tarde más. Toca el destino y desequípala para parar.",
        parkour_ready = "Más saltos tienen prioridad, aunque tardes más. Toca el destino.",
        parkour_surface = "Elige una superficie donde puedas pisar.",
        parkour_none = "No hay ruta entre las plataformas disponibles.",
        parkour_wait = "Espera a que aparezca tu personaje.",
        tp_search = "Buscar nombre o @usuario",
        tp_no_match = "Sin coincidencias",
        noclip_t = "Noclip", noclip_d = "Atraviesa paredes y objetos.",
        camnoclip_t = "Cam Noclip", camnoclip_d = "La cámara atraviesa las paredes en lugar de acercarse.",
        tp_select = "Selecciona un jugador", tp_button = "Teletransportar", tp_none = "No hay otros jugadores",
        n_tp_ok = "Teletransportado a %s.", n_tp_fail = "Jugador no encontrado o sin personaje.",
        n_tp_none = "Selecciona un jugador primero.",
        esp_box_t = "ESP Caja", esp_box_d = "Caja alrededor del jugador, ajustada al tamaño del avatar.",
        esp_name_t = "ESP Nombre", esp_name_d = "Nombre del jugador sobre la cabeza.",
        esp_dist_t = "ESP Distancia", esp_dist_d = "Distancia al jugador.",
        esp_unit_t = "Unidad de distancia",
        esp_arrow_t = "ESP Flecha", esp_arrow_d = "Flecha RGB sobre la cabeza; cuanto más cerca, más rápido el RGB.",
        esp_out_t = "ESP Contorno", esp_out_d = "Contorno fino que sigue la forma del avatar.",
        esp_thin_t = "Finura del contorno", esp_thin_d = "Mayor = contorno más sutil y fino.",
        fb_t = "Fullbright", fb_d = "Visión nocturna: elimina la oscuridad y la niebla.",
        antisit_t = "Anti-Sit", antisit_d = "Evita que tu personaje se siente en asientos.",
        rejoin_t = "Auto Rejoin", rejoin_d = "Te reconecta al servidor automáticamente si se cae tu internet.",
        n_rejoin = "Conexión perdida. Intentando reconectar...",
        themes_p_c = "Toca una barra para aplicar el tema. El círculo muestra el botón de minimizar.",
        n_theme_t = "Tema cambiado", n_theme_c = "Tema actualizado a: %s",
        n_partial_t = "Tema aplicado parcialmente",
        n_partial_c = "No se pudieron cargar todas las imágenes de %s.",
        cfg_p_t = "Guardado automático",
        cfg_p_c = "Todas las opciones (ESP, Misc, tema e idioma) se guardan automáticamente y se restauran al ejecutar de nuevo.",
        cfg_reset_t = "Restaurar valores",
        cfg_reset_d = "Devuelve todas las opciones a su valor predeterminado (Anti-Sit activado) y el tema predeterminado.",
        n_cfg_t = "Ajustes", n_cfg_c = "Opciones restauradas a los valores predeterminados.",
        lang_sec = "Idioma",
        dlg1_t = "Cerrar daphne hub", dlg1_c = "¿Seguro que quieres borrar el hub?",
        dlg_no = "No", dlg_yes = "Sí",
        dlg2_t = "Confirmación final",
        dlg2_c = "Esto borrará TODO y desactivará todas las funciones. ¿Estás completamente seguro?",
        dlg_yes2 = "Sí, borrar",
        info_p_t = "Cómo funciona",
        info_p_c = "Este script guarda automáticamente tu tema, opciones e idioma. Al ejecutarlo de nuevo, todo se restaura.",
        info_players = "Jugadores en el servidor",
    },
    ru = {
        tab_info = "Информация", tab_main = "Главная", tab_esp = "ESP", tab_misc = "Разное",
        tab_config = "Настройки", tab_themes = "Темы",
        sec_move = "Движение", sec_tp = "Телепорт к игроку",
        parkour_miss = "Поверхность не найдена. Нажмите на видимую платформу.",
        parkour_t = "Получить инструмент паркура",
        parkour_d = "Приоритет у маршрута с наибольшим числом прыжков, даже если он дольше. Нажмите на цель. Уберите инструмент для остановки.",
        parkour_ready = "Больше прыжков важнее скорости. Нажмите на цель.",
        parkour_surface = "Выберите поверхность, на которой можно стоять.",
        parkour_none = "Не удалось связать доступные платформы.",
        parkour_wait = "Дождитесь появления персонажа.",
        tp_search = "Имя или @пользователь",
        tp_no_match = "Игроки не найдены",
        noclip_t = "Noclip", noclip_d = "Проходите сквозь стены и объекты.",
        camnoclip_t = "Cam Noclip", camnoclip_d = "Камера проходит сквозь стены, а не приближается.",
        tp_select = "Выберите игрока", tp_button = "Телепорт", tp_none = "Других игроков нет",
        n_tp_ok = "Телепорт к %s выполнен.", n_tp_fail = "Игрок не найден или у него нет персонажа.",
        n_tp_none = "Сначала выберите игрока.",
        esp_box_t = "ESP Рамка", esp_box_d = "Рамка вокруг игрока по размеру аватара.",
        esp_name_t = "ESP Имя", esp_name_d = "Имя игрока над головой.",
        esp_dist_t = "ESP Дистанция", esp_dist_d = "Расстояние до игрока.",
        esp_unit_t = "Единица расстояния",
        esp_arrow_t = "ESP Стрелка", esp_arrow_d = "RGB-стрелка над головой; чем ближе, тем быстрее меняется цвет.",
        esp_out_t = "ESP Контур", esp_out_d = "Тонкий контур по форме аватара.",
        esp_thin_t = "Тонкость контура", esp_thin_d = "Больше = тоньше и незаметнее.",
        fb_t = "Fullbright", fb_d = "Ночное зрение: убирает темноту и туман.",
        antisit_t = "Anti-Sit", antisit_d = "Не даёт вашему персонажу садиться на сиденья.",
        rejoin_t = "Auto Rejoin", rejoin_d = "Автоматически возвращает вас на сервер при потере соединения.",
        n_rejoin = "Соединение потеряно. Пытаюсь переподключиться...",
        themes_p_c = "Нажмите на полосу, чтобы применить тему. Кружок показывает кнопку сворачивания.",
        n_theme_t = "Тема изменена", n_theme_c = "Тема обновлена: %s",
        n_partial_t = "Тема применена частично",
        n_partial_c = "Не удалось загрузить все изображения для %s.",
        cfg_p_t = "Автосохранение",
        cfg_p_c = "Все параметры (ESP, Разное, тема и язык) сохраняются автоматически и восстанавливаются при повторном запуске.",
        cfg_reset_t = "Сбросить настройки",
        cfg_reset_d = "Возвращает все параметры по умолчанию (Anti-Sit включён) и тему по умолчанию.",
        n_cfg_t = "Настройки", n_cfg_c = "Параметры сброшены по умолчанию.",
        lang_sec = "Язык",
        dlg1_t = "Закрыть daphne hub", dlg1_c = "Вы уверены, что хотите удалить хаб?",
        dlg_no = "Нет", dlg_yes = "Да",
        dlg2_t = "Окончательное подтверждение",
        dlg2_c = "Это удалит ВСЁ и отключит все функции. Вы абсолютно уверены?",
        dlg_yes2 = "Да, удалить",
        info_p_t = "Как это работает",
        info_p_c = "Скрипт автоматически сохраняет вашу тему, параметры и язык. При повторном запуске всё восстанавливается.",
        info_players = "Игроков на сервере",
    },
}

local Lang = Config.lang
if not Strings[Lang] then Lang = "en"; Config.lang = "en" end

local function T(key, ...)
    local s = (Strings[Lang] and Strings[Lang][key]) or Strings.en[key] or key
    if select("#", ...) > 0 then
        local okF, r = pcall(string.format, s, ...)
        if okF then return r end
    end
    return s
end

local RevMap = {}
do
    local ambiguous = {}
    for _, code in ipairs(LangOrder) do
        for key, txt in pairs(Strings[code]) do
            if RevMap[txt] and RevMap[txt] ~= key then ambiguous[txt] = true end
            RevMap[txt] = key
        end
    end
    for txt in pairs(ambiguous) do RevMap[txt] = nil end
end

local UIRefreshers = {}

-- ==================== FRASES POR PERSONAGEM E IDIOMA ====================
local ThemeQuotes = {
    en = {
        Daphne = {
            "I'm hungry... so hungry I could eat the whole world.",
            "Gluttony is the sin that never gets full.",
            "Eat or be eaten, that's all there is.",
            "You smell so delicious, Subaru.",
            "Even after devouring everything, my stomach is still empty.",
            "Hunger is the one truth in this world.",
            "Just a little taste... would that really be so bad?",
            "Everything alive is just a meal that hasn't been eaten yet.",
            "An empty stomach is the cruelest thing there is.",
            "I want to eat, I want to eat, I want to eat...",
            "The White Whale is so big... enough to feed everyone.",
            "Let me taste you, just once.",
        },
        Echidna = {
            "I am the Witch of Greed, Echidna.",
            "Shall we have tea together, Subaru?",
            "My thirst for knowledge can never be quenched.",
            "Curiosity is my one and only desire.",
            "Let's make a deal, you and I.",
            "A world without mysteries would be a boring world.",
            "Come, sit. The tea is getting cold.",
            "I want to know everything there is to know.",
            "You are fascinating, Natsuki Subaru.",
            "Prove to me that your wish is genuine.",
            "Knowledge is the only thing that truly satisfies me.",
            "Our little tea party is just beginning.",
        },
        Rem = {
            "Let's start from zero, Subaru-kun.",
            "Rem will always believe in you, Subaru-kun.",
            "Subaru-kun is Rem's hero.",
            "I love you, Subaru-kun. Every part of you.",
            "You don't have to carry everything alone.",
            "Rem is just a maid, but Rem is on your side.",
            "Even if the whole world turns against you, Rem will stay by your side.",
            "Thank you for saving Rem, Subaru-kun.",
            "Please keep smiling, Subaru-kun.",
            "No matter how long it takes, Rem will wait.",
            "Subaru-kun, you are wonderful just as you are.",
            "Rem has always been by your side.",
        },
        ["Emília"] = {
            "My name is Emilia. Just Emilia.",
            "I will become the queen and change this kingdom.",
            "I won't give up, no matter what.",
            "Thank you for staying with me, Subaru.",
            "Puck, I'm here.",
            "I want a future where no one has to cry.",
            "I'll do my best!",
            "Even if they call me a witch, I'll hold my head high.",
            "I want to get to know you better, Subaru.",
            "I'll never forget your kindness.",
            "I want to protect the people I love.",
            "Thank you for believing in me.",
        },
        Shaula = {
            "Shaula has waited four hundred years for this!",
            "Leave it to Shaula!",
            "Shaula only wants Master Echidna to be happy.",
            "Don't underestimate Shaula!",
            "Master, Shaula is right here!",
            "Four hundred years is a really long time, you know.",
            "Shaula never gave up on Master.",
            "Relax, Shaula will take care of everything.",
            "Nothing matters more to Shaula than Master.",
            "Shaula keeps her promises, got it?",
            "Shaula will see it through to the end!",
            "Shaula is the most loyal servant of all!",
        },
        Beatrice = {
            "I am Beatrice, keeper of the Forbidden Library.",
            "Betty has waited four hundred years for you.",
            "Take Betty's hand, Subaru.",
            "Don't treat Betty like a child, Subaru!",
            "Betty is Subaru's contracted spirit, isn't she?",
            "Betty will stay by your side, no matter what.",
            "Betty doesn't want to be alone anymore.",
            "Betty trusts you, Subaru.",
            "Fool... but that's exactly why Betty chose you.",
            "Betty wants to leave this library with you.",
            "Even small, Betty is a great spirit.",
            "This library kept Betty for four hundred years.",
        },
    },
    pt = {
        Daphne = {
            "Se você não pode comer, você morre, não é?",
            "Na vida, a Gula é o desejo mais importante de todos.",
            "Comer ou ser comido é a única relação neste mundo.",
            "Eu fico com mais fome apenas por existir...",
            "Subaruun tem um cheiro tão bom... Daphne quer devorar você.",
            "Fome... uma fome que nenhum banquete preenche.",
            "Daphne quer comer, Daphne quer comer, Daphne quer comer...",
            "Tudo o que existe neste mundo é uma refeição em potencial.",
            "Mesmo depois de comer o mundo inteiro, Daphne ainda terá fome.",
            "Um estômago vazio é a coisa mais cruel que existe.",
            "A Baleia Branca é enorme... muitas pessoas poderiam se fartar com ela.",
            "Você tem cara de saboroso, sabia?",
        },
        Echidna = {
            "Eu sou a Bruxa da Ganância, Echidna.",
            "Venha, sente-se e tome um chá comigo.",
            "Minha sede de conhecimento nunca será saciada.",
            "A curiosidade é o meu único desejo.",
            "Que tal fazermos um trato, Subaru?",
            "Um mundo sem mistérios seria um mundo sem sentido.",
            "O chá esfriou, mas a conversa está só começando.",
            "Quero conhecer tudo o que existe neste mundo.",
            "Você é fascinante, Natsuki Subaru.",
            "Prove que o seu desejo é verdadeiro.",
            "O conhecimento é a única coisa que realmente me satisfaz.",
            "Esta é a nossa pequena festa do chá, Subaru.",
        },
        Rem = {
            "Vamos recomeçar do zero, Subaru-kun.",
            "Rem sempre acreditará em você, Subaru-kun.",
            "Subaru-kun é o herói de Rem.",
            "Eu amo você, Subaru-kun. Tudo em você.",
            "Você não precisa carregar tudo sozinho.",
            "Rem é apenas uma serva, mas está do seu lado.",
            "Mesmo que o mundo inteiro te abandone, Rem ficará ao seu lado.",
            "Obrigada por ter salvado Rem, Subaru-kun.",
            "Por favor, continue sorrindo, Subaru-kun.",
            "Rem esperará, não importa quanto tempo leve.",
            "Subaru-kun, você é maravilhoso do jeito que é.",
            "Rem sempre esteve ao seu lado.",
        },
        ["Emília"] = {
            "Meu nome é Emília. Apenas Emília.",
            "Eu vou me tornar rainha e mudar este reino.",
            "Eu não vou desistir, aconteça o que acontecer.",
            "Obrigada por ficar comigo, Subaru.",
            "Puck, estou aqui.",
            "Eu quero um futuro em que ninguém precise chorar.",
            "Vou fazer o meu melhor!",
            "Mesmo que me chamem de bruxa, eu manterei a cabeça erguida.",
            "Eu quero conhecer você melhor, Subaru.",
            "Eu nunca vou esquecer a sua bondade.",
            "Eu quero proteger as pessoas que amo.",
            "Obrigada por acreditar em mim.",
        },
        Shaula = {
            "Shaula esperou quatrocentos anos por este momento!",
            "Pode deixar com a Shaula!",
            "Shaula só quer ver a Mestra Echidna feliz.",
            "Não subestime a Shaula!",
            "Mestra, Shaula está aqui!",
            "Quatrocentos anos é muito tempo, sabia?",
            "Shaula nunca desistiu da Mestra.",
            "Fique tranquilo, Shaula cuida de tudo.",
            "Nada é mais importante para Shaula do que a Mestra.",
            "Shaula cumpre o que promete, entendeu?",
            "Shaula vai até o fim!",
            "Shaula é a mais leal das servas!",
        },
        Beatrice = {
            "Eu sou Beatrice, guardiã da Biblioteca Proibida.",
            "Betty esperou quatrocentos anos por você.",
            "Pegue a mão de Betty, Subaru.",
            "Não trate Betty como criança, Subaru!",
            "Betty é o espírito contratado de Subaru, não é?",
            "Betty ficará ao seu lado, aconteça o que acontecer.",
            "Betty não quer mais ficar sozinha.",
            "Betty confia em você, Subaru.",
            "Tolo... mas é exatamente por isso que Betty te escolheu.",
            "Betty quer sair desta biblioteca com você.",
            "Mesmo pequena, Betty é uma grande espírito.",
            "Esta biblioteca guardou Betty por quatrocentos anos.",
        },
    },
    es = {
        Daphne = {
            "Tengo hambre... tanta que me comería el mundo entero.",
            "La Gula es el pecado que nunca se sacia.",
            "Comer o ser comido, eso es todo lo que hay.",
            "Hueles tan delicioso, Subaru.",
            "Aun después de devorarlo todo, mi estómago seguirá vacío.",
            "El hambre es la única verdad de este mundo.",
            "Solo un bocado... ¿tan malo sería?",
            "Todo lo que vive es una comida que aún no se ha comido.",
            "Un estómago vacío es lo más cruel que existe.",
            "Quiero comer, quiero comer, quiero comer...",
            "La Ballena Blanca es enorme... alcanzaría para alimentar a todos.",
            "Déjame probarte, solo una vez.",
        },
        Echidna = {
            "Soy la Bruja de la Avaricia, Echidna.",
            "¿Tomamos el té juntos, Subaru?",
            "Mi sed de conocimiento jamás se saciará.",
            "La curiosidad es mi único deseo.",
            "Hagamos un trato, tú y yo.",
            "Un mundo sin misterios sería un mundo aburrido.",
            "Ven, siéntate. El té se está enfriando.",
            "Quiero saberlo todo.",
            "Eres fascinante, Natsuki Subaru.",
            "Demuéstrame que tu deseo es sincero.",
            "El conocimiento es lo único que de verdad me satisface.",
            "Nuestra pequeña fiesta del té apenas comienza.",
        },
        Rem = {
            "Empecemos desde cero, Subaru-kun.",
            "Rem siempre creerá en ti, Subaru-kun.",
            "Subaru-kun es el héroe de Rem.",
            "Te quiero, Subaru-kun. Todo de ti.",
            "No tienes que cargar con todo tú solo.",
            "Rem es solo una sirvienta, pero está de tu lado.",
            "Aunque el mundo entero te dé la espalda, Rem se quedará contigo.",
            "Gracias por salvar a Rem, Subaru-kun.",
            "Por favor, sigue sonriendo, Subaru-kun.",
            "Por mucho que tarde, Rem esperará.",
            "Subaru-kun, eres maravilloso tal como eres.",
            "Rem siempre ha estado a tu lado.",
        },
        ["Emília"] = {
            "Mi nombre es Emilia. Solo Emilia.",
            "Me convertiré en reina y cambiaré este reino.",
            "No me rendiré, pase lo que pase.",
            "Gracias por quedarte conmigo, Subaru.",
            "Puck, estoy aquí.",
            "Quiero un futuro en el que nadie tenga que llorar.",
            "¡Haré lo mejor que pueda!",
            "Aunque me llamen bruja, mantendré la cabeza en alto.",
            "Quiero conocerte mejor, Subaru.",
            "Nunca olvidaré tu bondad.",
            "Quiero proteger a las personas que amo.",
            "Gracias por creer en mí.",
        },
        Shaula = {
            "¡Shaula esperó cuatrocientos años por esto!",
            "¡Déjaselo a Shaula!",
            "Shaula solo quiere que la Maestra Echidna sea feliz.",
            "¡No subestimes a Shaula!",
            "¡Maestra, Shaula está aquí!",
            "Cuatrocientos años es mucho tiempo, ¿sabes?",
            "Shaula nunca se rindió con la Maestra.",
            "Tranquilo, Shaula se encarga de todo.",
            "Nada es más importante para Shaula que la Maestra.",
            "Shaula cumple sus promesas, ¿entendido?",
            "¡Shaula llegará hasta el final!",
            "¡Shaula es la más leal de las sirvientas!",
        },
        Beatrice = {
            "Soy Beatrice, guardiana de la Biblioteca Prohibida.",
            "Betty esperó cuatrocientos años por ti.",
            "Toma la mano de Betty, Subaru.",
            "¡No trates a Betty como a una niña, Subaru!",
            "Betty es el espíritu contratado de Subaru, ¿verdad?",
            "Betty se quedará a tu lado pase lo que pase.",
            "Betty ya no quiere estar sola.",
            "Betty confía en ti, Subaru.",
            "Tonto... pero por eso mismo Betty te eligió.",
            "Betty quiere salir de esta biblioteca contigo.",
            "Aunque pequeña, Betty es un gran espíritu.",
            "Esta biblioteca guardó a Betty cuatrocientos años.",
        },
    },
    ru = {
        Daphne = {
            "Я голодна... так голодна, что съела бы весь мир.",
            "Чревоугодие — грех, который никогда не насыщается.",
            "Съесть или быть съеденным — вот и всё, что есть.",
            "Ты так вкусно пахнешь, Субару.",
            "Даже сожрав всё на свете, мой желудок останется пустым.",
            "Голод — единственная правда этого мира.",
            "Всего один кусочек... разве это так плохо?",
            "Всё живое — лишь трапеза, которую ещё не съели.",
            "Пустой желудок — самая жестокая вещь на свете.",
            "Хочу есть, хочу есть, хочу есть...",
            "Белый Кит такой огромный... хватит накормить всех.",
            "Дай мне попробовать тебя, всего раз.",
        },
        Echidna = {
            "Я — Ведьма Жадности, Ехидна.",
            "Выпьем чаю вместе, Субару?",
            "Моя жажда знаний никогда не утолится.",
            "Любопытство — моё единственное желание.",
            "Давай заключим сделку, ты и я.",
            "Мир без тайн был бы скучным миром.",
            "Садись. Чай стынет.",
            "Я хочу знать всё, что можно знать.",
            "Ты восхитителен, Нацуки Субару.",
            "Докажи, что твоё желание искренне.",
            "Только знание меня по-настоящему насыщает.",
            "Наше маленькое чаепитие только начинается.",
        },
        Rem = {
            "Начнём с нуля, Субару-кун.",
            "Рем всегда будет верить в тебя, Субару-кун.",
            "Субару-кун — герой Рем.",
            "Я люблю тебя, Субару-кун. Всего тебя.",
            "Тебе не нужно нести всё в одиночку.",
            "Рем всего лишь служанка, но она на твоей стороне.",
            "Даже если весь мир отвернётся, Рем останется рядом.",
            "Спасибо, что спас Рем, Субару-кун.",
            "Пожалуйста, улыбайся, Субару-кун.",
            "Сколько бы ни прошло времени, Рем будет ждать.",
            "Субару-кун, ты прекрасен таким, какой есть.",
            "Рем всегда была рядом с тобой.",
        },
        ["Emília"] = {
            "Меня зовут Эмилия. Просто Эмилия.",
            "Я стану королевой и изменю это королевство.",
            "Я не сдамся, что бы ни случилось.",
            "Спасибо, что остаёшься со мной, Субару.",
            "Пак, я здесь.",
            "Я хочу будущего, в котором никому не придётся плакать.",
            "Я постараюсь изо всех сил!",
            "Пусть зовут ведьмой — я не склоню головы.",
            "Я хочу узнать тебя получше, Субару.",
            "Я никогда не забуду твоей доброты.",
            "Я хочу защитить тех, кого люблю.",
            "Спасибо, что веришь в меня.",
        },
        Shaula = {
            "Шаула ждала этого четыреста лет!",
            "Предоставь это Шауле!",
            "Шаула хочет лишь, чтобы Госпожа Ехидна была счастлива.",
            "Не недооценивай Шаулу!",
            "Госпожа, Шаула здесь!",
            "Четыреста лет — это очень долго, знаешь ли.",
            "Шаула никогда не сдавалась ради Госпожи.",
            "Расслабься, Шаула обо всём позаботится.",
            "Для Шаулы нет ничего важнее Госпожи.",
            "Шаула держит свои обещания, ясно?",
            "Шаула дойдёт до конца!",
            "Шаула — самая верная из слуг!",
        },
        Beatrice = {
            "Я — Беатриче, хранительница Запретной библиотеки.",
            "Бетти ждала тебя четыреста лет.",
            "Возьми Бетти за руку, Субару.",
            "Не обращайся с Бетти как с ребёнком, Субару!",
            "Бетти — контрактный дух Субару, не так ли?",
            "Бетти будет рядом, что бы ни случилось.",
            "Бетти больше не хочет быть одна.",
            "Бетти доверяет тебе, Субару.",
            "Глупец... но именно поэтому Бетти тебя выбрала.",
            "Бетти хочет уйти из этой библиотеки вместе с тобой.",
            "Пусть Бетти и мала, она великий дух.",
            "Эта библиотека хранила Бетти четыреста лет.",
        },
    },
}

-- Nunca repete a mesma frase em execuções seguidas; na sessão só repete depois de esgotar a lista.
local SessionSeen = {}

local function RandomQuote(themeName)
    local byLang = ThemeQuotes[Lang] or ThemeQuotes.en
    local list = byLang[themeName] or ThemeQuotes.en[themeName]
    if not list or #list == 0 then return nil end

    local key = Lang .. "|" .. themeName
    local seen = SessionSeen[key]
    if not seen then seen = {}; SessionSeen[key] = seen end

    local lastTheme = Config.lastQuotes[key]
    local lastAny = Config.lastQuote

    local function build()
        local pool = {}
        for _, q in ipairs(list) do
            if q ~= lastTheme and q ~= lastAny and not seen[q] then pool[#pool + 1] = q end
        end
        return pool
    end

    local pool = build()
    if #pool == 0 then table.clear(seen); pool = build() end
    if #pool == 0 then
        for _, q in ipairs(list) do
            if q ~= lastTheme then pool[#pool + 1] = q end
        end
    end
    if #pool == 0 then pool = list end

    local quote = pool[math.random(1, #pool)]
    seen[quote] = true
    Config.lastQuotes[key] = quote
    Config.lastQuote = quote
    SaveConfig()
    return quote
end

local function Shade(c, k) return c:Lerp(Color3.new(0, 0, 0), k) end
local CurrentThemeName = StartThemeName
local CurrentTheme = ActiveThemes[CurrentThemeName]
local function LoadThemeImages(data)
    if data.WallpaperFile == data.ButtonFile then
        local asset = LoadImage(data.Wallpaper, data.WallpaperFile)
        return asset, asset
    end
    local done, button = false, nil
    task.spawn(function()
        local success, result = pcall(LoadImage, data.Button, data.ButtonFile)
        done = true
        if success then button = result else warn("[daphne hub] Botão", result) end
    end)
    local wall = LoadImage(data.Wallpaper, data.WallpaperFile)
    local deadline = os.clock() + 12
    while Active and not done and os.clock() < deadline do task.wait() end
    return wall, button
end
-- ==================== HELPERS DE UI PERSONALIZADA ====================
local COL_TEXT = Color3.fromRGB(245, 245, 252)
local COL_SUB = Color3.fromRGB(185, 185, 202)
local COL_CARD = Color3.fromRGB(24, 24, 32)
local COL_LINE = Color3.fromRGB(130, 130, 150)

local function Corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = radius
    c.Parent = parent
    return c
end

-- Só dispara em toque/clique CURTO. Arrastar para rolar não dispara.
local function OnTap(btn, fn)
    local downPos = nil
    Track(btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            downPos = input.Position
        end
    end))
    Track(btn.InputEnded:Connect(function(input)
        if (input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch) and downPos then
            local moved = (input.Position - downPos).Magnitude
            downPos = nil
            if moved < 12 and Active then fn() end
        end
    end))
end

local function MakeCard(container, order, height)
    local f = Instance.new("Frame")
    f.BackgroundColor3 = COL_CARD
    f.BackgroundTransparency = CARD_TRANSPARENCY
    f.BorderSizePixel = 0
    f.Size = UDim2.new(1, 0, 0, height)
    f.LayoutOrder = order
    f.Parent = container
    Corner(f, UDim.new(0, 10))
    local s = Instance.new("UIStroke")
    s.Color = COL_LINE
    s.Thickness = 1
    s.Transparency = 0.55
    s.Parent = f
    return f, s
end

local function MakeText(parent, text, size, font, color, pos, sz)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Font = font
    l.TextSize = size
    l.TextColor3 = color
    l.TextStrokeColor3 = Color3.new(0, 0, 0)
    l.TextStrokeTransparency = 0.75
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextTruncate = Enum.TextTruncate.AtEnd
    l.Text = text
    l.Position = pos
    l.Size = sz
    l.Parent = parent
    return l
end

local function MakeTapOverlay(parent)
    local btn = Instance.new("TextButton")
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.Size = UDim2.fromScale(1, 1)
    btn.ZIndex = 10
    btn.Parent = parent
    return btn
end

-- trava/destrava a rolagem da aba enquanto o usuário mexe num controle interno
local function LockScroll(container, locked)
    pcall(function() container.ScrollingEnabled = not locked end)
end

-- A interface usa apenas componentes nativos. Nenhum download de código na inicialização.
local function CreateWindow()
    local win = {tabs = {}, selected = 1}
    local gui = Instance.new("ScreenGui")
    OnShutdown(function() gui:Destroy() end)
    gui.Name = "DaphneHub"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 10
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    Mount(gui)

    local function add(kind, parent, props)
        local obj = Instance.new(kind)
        if obj:IsA("GuiObject") then
            obj.BackgroundTransparency = 1
            obj.BorderSizePixel = 0
        end
        for key, value in pairs(props) do obj[key] = value end
        obj.Parent = parent
        return obj
    end

    local full = UDim2.fromScale(1, 1)
    local function stack(parent, gap, pad)
        add("UIListLayout", parent, {
            SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap),
        })
        if pad then
            local p = UDim.new(0, pad)
            add("UIPadding", parent, {PaddingTop=p, PaddingBottom=p, PaddingLeft=p, PaddingRight=p})
        end
    end

    local function label(parent, value, size, bold, order)
        local l = MakeText(parent, value, size, bold and Enum.Font.GothamBold or Enum.Font.Gotham,
            bold and COL_TEXT or Color3.fromRGB(223, 221, 235), UDim2.new(), UDim2.new(1, 0, 0, 0))
        l.TextTruncate = Enum.TextTruncate.None
        l.TextWrapped = true
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.LayoutOrder = order
        return l
    end

    local function button(parent, value, pos, size, callback)
        local b = add("TextButton", parent, {
            Text = value, Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = COL_TEXT,
            TextWrapped = true, Position = pos, Size = size,
        })
        Corner(b, UDim.new(0, 7))
        b.Activated:Connect(function() if Active then callback() end end)
        return b
    end

    local root = add("Frame", gui, {
        Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Active = true, BackgroundTransparency = 0, ClipsDescendants = true,
    })
    win.Root = root
    Corner(root, UDim.new(0, 14))
    local border = add("UIStroke", root, {Thickness = 1.5, Transparency = 0.18})
    local wall = add("ImageLabel", root, {
        Name = "Wallpaper", Size = full, Image = "", ScaleType = Enum.ScaleType.Crop,
        ImageTransparency = BG_TRANSPARENCY, ZIndex = 1,
    })
    Corner(wall, UDim.new(0, 14))
    win.Wallpaper = wall
    local shade = add("Frame", root, {
        Size = full, ZIndex = 2, BackgroundColor3 = Color3.fromRGB(10, 9, 20), BackgroundTransparency = 0.62,
    })
    Corner(shade, UDim.new(0, 14))
    add("UIGradient", shade, {
        Rotation = 30, Transparency = NumberSequence.new(0, 0.55),
    })

    local scale = add("UIScale", root, {Scale = 1})
    local expanded = false
    local function resize()
        local vs = gui.AbsoluteSize
        if vs.X <= 0 or vs.Y <= 0 then
            root.Size = UDim2.fromOffset(436, 306)
            return
        end
        local w, h = math.max(vs.X - 20, 1), math.max(vs.Y - 20, 1)
        scale.Scale = math.min(1, w / 436, h / 306)
        w, h = math.floor(w / scale.Scale), math.floor(h / scale.Scale)
        if not expanded then
            w = math.min(w, math.clamp(math.floor(vs.X * 0.4), 460, 560))
            h = math.min(h, math.clamp(math.floor(vs.Y * 0.52), 335, 475))
        end
        root.Size = UDim2.fromOffset(w, h)
        root.Position = UDim2.fromScale(0.5, 0.5)
    end
    Track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
    resize()

    local bar = add("Frame", root, {Size = UDim2.new(1, 0, 0, 42), ZIndex = 3})
    local drag = add("Frame", bar, {Size = UDim2.new(1, -130, 1, 0), Active = true})
    MakeText(drag, "daphne hub", 17, Enum.Font.GothamBold, COL_TEXT, UDim2.fromOffset(15, 0), UDim2.fromOffset(108, 42))
    MakeText(drag, "by Kai", 12, Enum.Font.GothamMedium, COL_SUB, UDim2.fromOffset(125, 1), UDim2.fromOffset(64, 42))
    local line = add("Frame", bar, {Size = UDim2.new(1, -24, 0, 1), Position = UDim2.fromOffset(12, 41), BackgroundTransparency = 0.35})
    local held, start, origin
    drag.InputBegan:Connect(function(input)
        if expanded or held then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            held, start, origin = input, input.Position, root.AbsolutePosition + root.AbsoluteSize * 0.5
        end
    end)
    Track(UserInputService.InputEnded:Connect(function(input)
        if input == held then held = nil end
    end))
    Track(UserInputService.InputChanged:Connect(function(input)
        if not held or (input ~= held and (held.UserInputType ~= Enum.UserInputType.MouseButton1
            or input.UserInputType ~= Enum.UserInputType.MouseMovement)) then return end
        local delta, bounds, half = input.Position - start, gui.AbsoluteSize, root.AbsoluteSize * 0.5
        root.Position = UDim2.fromOffset(
            math.clamp(origin.X + delta.X, half.X, math.max(half.X, bounds.X - half.X)),
            math.clamp(origin.Y + delta.Y, half.Y, math.max(half.Y, bounds.Y - half.Y)))
    end))

    function win:Minimize()
        held = nil
        root.Visible = not root.Visible
    end
    Track(UserInputService.InputBegan:Connect(function(input, handled)
        if not handled and input.KeyCode == Enum.KeyCode.LeftControl then win:Minimize() end
    end))
    button(bar, "—", UDim2.new(1,-124,0,3), UDim2.fromOffset(38,36), function() win:Minimize() end)
    button(bar, "□", UDim2.new(1,-85,0,3), UDim2.fromOffset(38,36), function()
        expanded = not expanded
        resize()
    end)
    button(bar, "×", UDim2.new(1,-46,0,3), UDim2.fromOffset(38,36), function()
        if win.OnClose then win.OnClose() end
    end).TextSize = 22

    local function scroll(parent, pos, size)
        local pane = add("ScrollingFrame", parent, {
            Position = pos, Size = size, ZIndex = 3, CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
            ScrollBarThickness = 3, ScrollBarImageColor3 = COL_SUB, ClipsDescendants = true,
        })
        stack(pane, 7, 7)
        return pane
    end
    local menu = scroll(root, UDim2.fromOffset(4, 46), UDim2.new(0, 142, 1, -51))
    local paints = {}
    function win:SelectTab(idx)
        self.selected = idx
        for i, tab in ipairs(self.tabs) do
            tab.Container.Visible = i == idx
            tab.Nav.BackgroundTransparency = i == idx and 0.1 or 0.54
            tab.Nav.BackgroundColor3 = i == idx and Shade(CurrentTheme.Accent, 0.4) or COL_CARD
            tab.Nav.Font = i == idx and Enum.Font.GothamBold or Enum.Font.GothamMedium
        end
    end

    function win:RefreshTheme()
        root.BackgroundColor3 = Shade(CurrentTheme.Accent, 0.88)
        border.Color, line.BackgroundColor3 = CurrentTheme.BorderColor, CurrentTheme.Accent
        self:SelectTab(self.selected)
        for _, paint in ipairs(paints) do paint() end
    end

    local Tab = {}
    Tab.__index = Tab
    function win:AddTab(key)
        local idx = #self.tabs + 1
        local nav = button(menu, T(key), UDim2.new(), UDim2.new(1, 0, 0, 34), function() self:SelectTab(idx) end)
        nav.LayoutOrder, nav.TextSize = idx, 13
        local pane = scroll(root, UDim2.fromOffset(147, 46), UDim2.new(1, -155, 1, -51))
        pane.Name, pane.Visible = key, idx == 1
        local tab = setmetatable({Container = pane, Nav = nav, Key = key, order = 0}, Tab)
        self.tabs[idx] = tab
        return tab
    end

    function Tab:AddSection(title)
        self.order += 1
        label(self.Container, title, 15, true, self.order)
    end

    local function card(tab, cfg, reserve)
        tab.order += 1
        local frame = MakeCard(tab.Container, tab.order, 0)
        frame.AutomaticSize = Enum.AutomaticSize.Y
        frame.BackgroundTransparency = ELEMENT_TRANSPARENCY
        local body = add("Frame", frame, {
            Size = UDim2.new(1, -reserve, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        })
        stack(body, 4, 11)
        label(body, cfg.Title, 14, true, 1)
        local description = cfg.Description or cfg.Content
        if description and description ~= "" then label(body, description, 12, false, 2) end
        return frame, body
    end

    function Tab:AddParagraph(cfg)
        card(self, cfg, 0)
    end

    function Tab:AddButton(cfg)
        local frame = card(self, cfg, 32)
        MakeText(frame, "›", 22, Enum.Font.GothamBold, COL_TEXT, UDim2.new(1,-24,0,0), UDim2.new(0,22,1,0))
        MakeTapOverlay(frame).Activated:Connect(cfg.Callback)
    end

    function Tab:AddToggle(key, cfg)
        local frame = card(self, cfg, 50)
        frame.Name = key
        local track = add("Frame", frame, {
            Position = UDim2.new(1,-48,0.5,-10), Size = UDim2.fromOffset(38,20), BackgroundTransparency = 0,
        })
        Corner(track, UDim.new(1,0))
        local knob = add("Frame", track, {
            Size = UDim2.fromOffset(14,14), BackgroundTransparency = 0, BackgroundColor3 = COL_TEXT,
        })
        Corner(knob, UDim.new(1,0))
        local control = {Value = cfg.Default}
        local function paint()
            track.BackgroundColor3 = control.Value and CurrentTheme.Accent or Color3.fromRGB(78, 78, 94)
            knob.Position = UDim2.fromOffset(control.Value and 21 or 3, 3)
        end
        table.insert(paints, paint)
        paint()
        function control:SetValue(v)
            if self.Value == v then return end
            self.Value = v
            paint()
            cfg.Callback(v)
        end
        MakeTapOverlay(frame).Activated:Connect(function() control:SetValue(not control.Value) end)
        return control
    end

    function Tab:AddDropdown(key, cfg)
        local frame, body = card(self, cfg, 0)
        frame.Name = key
        local control = {Value = cfg.Values[cfg.Default]}
        local choices = {}
        local selector = button(body, control.Value .. "  ▾", UDim2.new(), UDim2.new(1,0,0,30), function()
            for _, opt in ipairs(choices) do opt.Visible = not opt.Visible end
        end)
        selector.LayoutOrder = 3
        selector.BackgroundColor3, selector.BackgroundTransparency = COL_CARD, 0.2
        function control:SetValue(value)
            for _, opt in ipairs(choices) do opt.Visible = false end
            self.Value, selector.Text = value, value .. "  ▾"
            cfg.Callback(value)
        end
        for i, value in ipairs(cfg.Values) do
            local opt = button(body, value, UDim2.new(), UDim2.new(1,0,0,30), function() control:SetValue(value) end)
            opt.LayoutOrder, opt.Visible = i + 3, false
            opt.BackgroundColor3, opt.BackgroundTransparency = COL_CARD, 0.25
            choices[i] = opt
        end
        return control
    end

    function win:Dialog(cfg)
        local mask = add("TextButton", root, {
            Size = full, Text = "", AutoButtonColor = false, ZIndex = 20,
            BackgroundColor3 = Color3.new(0,0,0), BackgroundTransparency = 0.32,
        })
        Corner(mask, UDim.new(0, 14))
        local panel = add("Frame", mask, {
            Size = UDim2.fromOffset(372,0), AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromScale(0.5,0.5), AnchorPoint = Vector2.new(0.5,0.5),
            BackgroundColor3 = COL_CARD, BackgroundTransparency = 0,
        })
        Corner(panel, UDim.new(0, 12))
        stack(panel, 12, 18)
        label(panel, cfg.Title, 17, true, 1)
        label(panel, cfg.Content, 14, false, 2)
        local row = add("Frame", panel, {Size = UDim2.new(1,0,0,38), LayoutOrder = 3})
        for i, opt in ipairs(cfg.Buttons) do
            local b = button(row, opt.Title, UDim2.new((i-1)*0.5,(i-1)*4,0,0), UDim2.new(0.5,-4,1,0), function()
                mask:Destroy()
                opt.Callback()
            end)
            b.BackgroundTransparency = 0
            b.BackgroundColor3 = i == 1 and Color3.fromRGB(62,62,75) or Shade(CurrentTheme.Accent,0.38)
        end
    end

    local notices = add("Frame", gui, {
        AnchorPoint = Vector2.new(1,0), Position = UDim2.new(1,-12,0,12), Size = UDim2.new(1,-24,1,-24), ZIndex = 6,
    })
    add("UISizeConstraint", notices, {MaxSize = Vector2.new(305, 4096)})
    stack(notices, 6)
    local queue = {}
    function win:Notify(cfg)
        if not Active then return end
        if #queue >= 3 then table.remove(queue, 1):Destroy() end
        local note = add("Frame", notices, {
            Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = COL_CARD, BackgroundTransparency = 0.06,
        })
        table.insert(queue, note)
        Corner(note, UDim.new(0, 10))
        add("UIStroke", note, {Color = CurrentTheme.BorderColor, Transparency = 0.3})
        stack(note, 4, 12)
        label(note, cfg.Title, 14, true, 1)
        label(note, cfg.Content, 13, false, 2)
        task.delay(cfg.Duration or 4, function()
            local i = table.find(queue, note)
            if i then table.remove(queue, i):Destroy() end
        end)
    end
    return win
end

-- WindUI é incorporado no fim do arquivo. As abas também recebem os cartões
-- personalizados do hub na mesma área rolável dos componentes WindUI.
local function CreateWindWindow()
    local wind
    local panel
    OnShutdown(function()
        if not wind then return end
        if panel and not panel.Destroyed then
            local okDestroy = pcall(function() panel:Destroy() end)
            if okDestroy then return end
        end
        -- Falha antes de CreateWindow terminar.
        for _, key in ipairs({"ScreenGui", "NotificationGui", "DropdownGui", "TooltipGui"}) do
            if wind[key] then pcall(function() wind[key]:Destroy() end) end
        end
        wind.Creator.DisconnectAll()
    end)
    BuildWindUI(function(lib) wind = lib end)
    local layers = {wind.ScreenGui, wind.DropdownGui, wind.TooltipGui, wind.NotificationGui}
    for i, layer in ipairs(layers) do
        layer.DisplayOrder = 9 + i
        if not layer.Parent then Mount(layer) end
    end
    local notices = wind.NotificationGui:FindFirstChildOfClass("Frame")
    local layout = notices and notices:FindFirstChildOfClass("UIListLayout")
    if layout then layout.VerticalAlignment = Enum.VerticalAlignment.Top end

    local function themeKey(name) return "Daphne / " .. name end
    for _, name in ipairs(ActiveOrder) do
        local accent = ActiveThemes[name].Accent
        local skin = table.clone(wind:GetThemes().Dark)
        skin.Name = themeKey(name)
        skin.Accent = Shade(accent, 0.82)
        skin.Background = Shade(accent, 0.90)
        skin.Dialog = Shade(accent, 0.82)
        skin.Button = Shade(accent, 0.52)
        skin.Icon = accent:Lerp(COL_TEXT, 0.42)
        skin.Primary, skin.Toggle, skin.Slider, skin.Checkbox = accent, accent, accent, accent
        skin.ElementBackground = Shade(accent, 0.84)
        skin.ElementBackgroundTransparency = 0.32
        skin.PanelBackground = Shade(accent, 0.93)
        skin.PanelBackgroundTransparency = 0.70
        wind:AddTheme(skin)
    end

    panel = wind:CreateWindow({
        Title = "daphne hub", Author = "by Kai", Theme = themeKey(CurrentThemeName),
        Size = UDim2.fromOffset(560, 410), MinSize = Vector2.new(450, 318),
        SideBarWidth = 158, Radius = 15, AutoScale = true, Resizable = true,
        ToggleKey = Enum.KeyCode.LeftControl, Background = "", BackgroundImageTransparency = 0.24,
        HideSearchBar = true, ScrollBarEnabled = true, NewElements = false,
    })
    panel.IsOpenButtonEnabled = false -- já existe o botão circular de cada tema
    panel:OnDestroy(ShutdownEverything)
    local win = {
        Root = panel.UIElements.Main, Wallpaper = panel.UIElements.Main.Background.ImageLabel,
        tabs = {}, Wind = true,
    }
    panel.DaphneClose = function()
        if Active and win.OnClose then win.OnClose() end
    end
    function win:Minimize() panel:Toggle() end
    function win:Notify(cfg)
        if Active then wind:Notify(cfg) end
    end
    function win:Dialog(cfg)
        for i, opt in ipairs(cfg.Buttons) do
            opt.Variant = i == 1 and "Secondary" or "Primary"
        end
        return panel:Dialog(cfg)
    end
    function win:RefreshTheme()
        wind:SetTheme(themeKey(CurrentThemeName))
    end

    local icons = {
        tab_info = "info", tab_main = "house", tab_esp = "eye",
        tab_misc = "layout-grid", tab_config = "settings", tab_themes = "palette",
    }
    local Tab = {}
    Tab.__index = Tab
    function win:AddTab(key)
        local page = panel:Tab({Title = T(key), Icon = icons[key], IconThemed = true})
        local tab = setmetatable({
            Key = key, Page = page, Nav = page.UIElements.Main.Frame.TextLabel,
            Container = page.UIElements.ContainerFrame,
            Canvas = page.UIElements.ContainerFrameCanvas,
        }, Tab)
        table.insert(self.tabs, tab)
        return tab
    end
    function win:SelectTab(index)
        panel:SelectTab(index)
    end
    function Tab:AddParagraph(cfg)
        return self.Page:Paragraph({Title = cfg.Title, Desc = cfg.Content})
    end
    function Tab:AddSection(title)
        return self.Page:Section({Title = title, TextSize = 16})
    end
    function Tab:AddButton(cfg)
        return self.Page:Button({Title = cfg.Title, Desc = cfg.Description, Callback = cfg.Callback})
    end
    function Tab:AddToggle(_, cfg)
        local toggle = self.Page:Toggle({
            Title = cfg.Title, Desc = cfg.Description, Value = cfg.Default, Callback = cfg.Callback,
        })
        return { SetValue = function(_, v)
            if toggle.Value ~= v then toggle:Set(v, true) end
        end }
    end
    function Tab:AddDropdown(_, cfg)
        local previous = cfg.Values[cfg.Default]
        local dropdown = self.Page:Dropdown({
            Title = cfg.Title, Values = cfg.Values, Value = previous, Multi = false, AllowNone = false,
            MenuWidth = 128,
            Callback = function(v)
                if v ~= previous and table.find(cfg.Values, v) then
                    previous = v
                    cfg.Callback(v)
                end
            end,
        })
        return { SetValue = function(_, v) dropdown:Select(v) end }
    end
    return win
end

local Window = BuildWindUI and CreateWindWindow() or CreateWindow()
local function Notify(cfg) Window:Notify(cfg) end
-- ==================== BOTÃO MINIMIZAR ====================
do
    MinimizerGui = Instance.new("ScreenGui")
    MinimizerGui.Name = "DaphneMinimizer"
    MinimizerGui.ResetOnSpawn = false
    MinimizerGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    MinimizerGui.DisplayOrder = 15
    Mount(MinimizerGui)

    MinimizerBtnObj = Instance.new("ImageButton")
    MinimizerBtnObj.Name = "MinBtn"
    MinimizerBtnObj.Size = UDim2.fromOffset(52, 52)
    MinimizerBtnObj.Position = UDim2.new(0, 20, 0.5, -26)
    MinimizerBtnObj.BackgroundTransparency = 0
    MinimizerBtnObj.BorderSizePixel = 0
    MinimizerBtnObj.AutoButtonColor = false
    MinimizerBtnObj.Image = ""
    MinimizerBtnObj.BackgroundColor3 = COL_CARD
    local initial = MakeText(MinimizerBtnObj, "D", 21, Enum.Font.GothamBold, COL_TEXT, UDim2.new(), UDim2.fromScale(1,1))
    initial.Name = "Initial"
    initial.TextXAlignment = Enum.TextXAlignment.Center
    MinimizerBtnObj.ScaleType = Enum.ScaleType.Crop
    MinimizerBtnObj.ResampleMode = Enum.ResamplerMode.Default
    MinimizerBtnObj.Parent = MinimizerGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = MinimizerBtnObj

    local scale = Instance.new("UIScale")
    scale.Scale = 1
    scale.Parent = MinimizerBtnObj

    MinimizerOutline = Instance.new("UIStroke")
    MinimizerOutline.Name = "DaphneOutline"
    MinimizerOutline.Color = CurrentTheme.BorderColor
    MinimizerOutline.Thickness = 1.5
    MinimizerOutline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    MinimizerOutline.LineJoinMode = Enum.LineJoinMode.Round
    MinimizerOutline.Parent = MinimizerBtnObj

    local function tweenScale(target)
        pcall(function()
            TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = target }):Play()
        end)
    end

    Track(MinimizerBtnObj.MouseEnter:Connect(function() tweenScale(1.1) end))
    Track(MinimizerBtnObj.MouseLeave:Connect(function() tweenScale(1) end))

    local dragging, moved, dragStart, startPos = false, false, nil, nil

    Track(MinimizerBtnObj.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved, dragStart, startPos = true, false, input.Position, MinimizerBtnObj.Position
        end
    end))

    Track(MinimizerBtnObj.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))

    Track(UserInputService.InputChanged:Connect(function(input)
        if not dragging or not MinimizerBtnObj then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if not dragStart or not startPos then return end
        local delta = input.Position - dragStart
        if delta.Magnitude > 8 then
            moved = true
            MinimizerBtnObj.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end))

    Track(MinimizerBtnObj.MouseButton1Click:Connect(function()
        if not Active or moved then return end
        Window:Minimize()
    end))
end

-- ==================== FECHAR (X da GUI: 2 confirmações) ====================
local origDialog = Window.Dialog
local CloseDialogOpen = false

local function AskDeleteHub()
    if not Active or ShuttingDown or not Window or CloseDialogOpen then return end
    CloseDialogOpen = true

    origDialog(Window, {
        Title = T("dlg1_t"),
        Content = T("dlg1_c"),
        Buttons = {
            { Title = T("dlg_no"), Callback = function() CloseDialogOpen = false end },
            { Title = T("dlg_yes"), Callback = function()
                task.delay(0.3, function()
                    if not Active or ShuttingDown then return end
                    origDialog(Window, {
                        Title = T("dlg2_t"),
                        Content = T("dlg2_c"),
                        Buttons = {
                            { Title = T("dlg_no"), Callback = function() CloseDialogOpen = false end },
                            { Title = T("dlg_yes2"), Callback = function()
                                CloseDialogOpen = false
                                ShutdownEverything()
                            end }
                        }
                    })
                end)
            end }
        }
    })
end

Window.OnClose = AskDeleteHub

-- ==================== ABAS ====================
local InfoTab = Window:AddTab("tab_info")
local Main = Window:AddTab("tab_main")
local ESPTab = Window:AddTab("tab_esp")
local MiscTab = Window:AddTab("tab_misc")
local ConfigTab = Window:AddTab("tab_config")
local ThemesTab = Window:AddTab("tab_themes")

local Toggles = {}
local Dropdowns = {}
local OutlineSlider = nil

local function AddSetting(tab, key, titleKey, descKey, onChange)
    Toggles[key] = tab:AddToggle("T_" .. key, {
        Title = T(titleKey),
        Description = T(descKey),
        Default = Settings[key],
        Callback = function(v)
            if not Active then return end
            Settings[key] = v
            SaveConfig()
            if onChange then onChange(v) end
        end
    })
end

-- ==================== TROCA DE IDIOMA ====================
local function Retranslate()
    for _, d in ipairs(Window.Root:GetDescendants()) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
            local key = RevMap[d.Text]
            if key then d.Text = T(key) end
        end
    end
    for _, tab in ipairs(Window.tabs) do
        tab.Nav.Text = T(tab.Key)
        if tab.Page then tab.Page.Title = tab.Nav.Text end
    end
end

local LangBars = {}

local function SetLangSelected()
    for code, b in pairs(LangBars) do
        local sel = (code == Lang)
        b.stroke.Color = sel and Color3.new(1, 1, 1) or COL_LINE
        b.stroke.Thickness = sel and 2 or 1
        b.stroke.Transparency = sel and 0 or 0.55
        b.label.Text = sel and ("✓  " .. LangNames[code]) or LangNames[code]
    end
end

local function ApplyLanguage(code)
    if not Active or not Strings[code] or code == Lang then return end
    Lang = code
    Config.lang = code
    SaveConfig()
    Retranslate()
    SetLangSelected()
    for _, fn in pairs(UIRefreshers) do pcall(fn) end
    Notify({ Title = T("lang_sec"), Content = LangNames[code], Duration = 3 })
end

-- ==================== ABA INFORMAÇÕES ====================
local function BuildInfoUI(tab)
    local container = tab.Container
    if typeof(container) ~= "Instance" then return false end

    -- cartão do usuário: avatar à ESQUERDA, nomes à direita (layout horizontal garantido)
    local profile = MakeCard(container, 100, 84)

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.Parent = profile

    local hLayout = Instance.new("UIListLayout")
    hLayout.FillDirection = Enum.FillDirection.Horizontal
    hLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    hLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    hLayout.SortOrder = Enum.SortOrder.LayoutOrder
    hLayout.Padding = UDim.new(0, 12)
    hLayout.Parent = profile

    local avatar = Instance.new("ImageLabel")
    avatar.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
    avatar.BorderSizePixel = 0
    avatar.Size = UDim2.fromOffset(64, 64)
    avatar.ScaleType = Enum.ScaleType.Crop
    avatar.LayoutOrder = 1
    avatar.Parent = profile
    Corner(avatar, UDim.new(1, 0))

    local textCol = Instance.new("Frame")
    textCol.BackgroundTransparency = 1
    textCol.Size = UDim2.new(1, -76, 1, 0)
    textCol.LayoutOrder = 2
    textCol.Parent = profile

    local vLayout = Instance.new("UIListLayout")
    vLayout.FillDirection = Enum.FillDirection.Vertical
    vLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    vLayout.SortOrder = Enum.SortOrder.LayoutOrder
    vLayout.Padding = UDim.new(0, 2)
    vLayout.Parent = textCol

    local nameLbl = MakeText(textCol, LocalPlayer.DisplayName, 18, Enum.Font.GothamBold, COL_TEXT,
        UDim2.new(), UDim2.new(1, 0, 0, 24))
    nameLbl.LayoutOrder = 1
    local userLbl = MakeText(textCol, "@" .. LocalPlayer.Name, 14, Enum.Font.Gotham, COL_SUB,
        UDim2.new(), UDim2.new(1, 0, 0, 20))
    userLbl.LayoutOrder = 2

    task.spawn(function()
        local okT, content = pcall(function()
            return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
        end)
        if okT and content and avatar.Parent then avatar.Image = content end
    end)

    -- jogadores no servidor
    local card = MakeCard(container, 101, 54)
    local playersLbl = MakeText(card, "", 12, Enum.Font.Gotham, COL_SUB,
        UDim2.fromOffset(14, 7), UDim2.new(1, -28, 0, 16))
    local playersVal = MakeText(card, "", 16, Enum.Font.GothamBold, COL_TEXT,
        UDim2.fromOffset(14, 25), UDim2.new(1, -28, 0, 22))

    local function UpdatePlayers(exclude)
        local n = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= exclude then n += 1 end
        end
        playersVal.Text = string.format("%d / %d", n, Players.MaxPlayers)
    end

    UIRefreshers.info = function() playersLbl.Text = T("info_players") end
    UIRefreshers.info()
    UpdatePlayers()

    Track(Players.PlayerAdded:Connect(function() UpdatePlayers() end))
    Track(Players.PlayerRemoving:Connect(function(p) UpdatePlayers(p) end))
    return true
end

InfoTab:AddParagraph({ Title = T("info_p_t"), Content = T("info_p_c") })
BuildInfoUI(InfoTab)

-- ==================== MAIN: NOCLIP (robusto e leve) ====================
-- Mantém uma lista em cache das peças do personagem (atualizada por eventos, sem GetDescendants por frame).
-- Se o jogo tentar reativar CanCollide, o evento reverte na hora.
local NC = { on = false, parts = {}, partConns = {}, charConns = {}, stepConn = nil, charAddedConn = nil }

local function NCUntrack(part)
    local c = NC.partConns[part]
    if c then c:Disconnect(); NC.partConns[part] = nil end
    NC.parts[part] = nil
end

local function NCTrack(part)
    if not part:IsA("BasePart") or NC.parts[part] ~= nil then return end
    NC.parts[part] = part.CanCollide
    part.CanCollide = false
    NC.partConns[part] = part:GetPropertyChangedSignal("CanCollide"):Connect(function()
        if NC.on and part.CanCollide then part.CanCollide = false end
    end)
end

local function NCClearChar(restore)
    for _, c in ipairs(NC.charConns) do c:Disconnect() end
    NC.charConns = {}
    for part, orig in pairs(NC.parts) do
        if NC.partConns[part] then NC.partConns[part]:Disconnect() end
        if restore and orig and part.Parent then pcall(function() part.CanCollide = true end) end
    end
    NC.parts, NC.partConns = {}, {}
end

local function NCBind(char)
    NCClearChar(false)
    if not char then return end
    for _, d in ipairs(char:GetDescendants()) do NCTrack(d) end
    table.insert(NC.charConns, char.DescendantAdded:Connect(NCTrack))
    table.insert(NC.charConns, char.DescendantRemoving:Connect(NCUntrack))
end

local function SetNoclip(on)
    if on then
        if NC.on then return end
        NC.on = true
        NCBind(LocalPlayer.Character)
        NC.charAddedConn = LocalPlayer.CharacterAdded:Connect(function(char)
            if not NC.on then return end
            char:WaitForChild("HumanoidRootPart", 10)
            if NC.on then NCBind(char) end
        end)
        NC.stepConn = RunService.Stepped:Connect(function()
            for part in pairs(NC.parts) do
                if part.CanCollide then part.CanCollide = false end
            end
        end)
    else
        if not NC.on then return end
        NC.on = false
        if NC.stepConn then NC.stepConn:Disconnect(); NC.stepConn = nil end
        if NC.charAddedConn then NC.charAddedConn:Disconnect(); NC.charAddedConn = nil end
        NCClearChar(true)
    end
end

OnShutdown(function() SetNoclip(false) end)

local camOrigMode, camConn
local function SetCamNoclip(on)
    if on then
        if camConn then return end
        camOrigMode = LocalPlayer.DevCameraOcclusionMode
        pcall(function() LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam end)
        camConn = LocalPlayer:GetPropertyChangedSignal("DevCameraOcclusionMode"):Connect(function()
            if Active and Settings.CamNoclip
            and LocalPlayer.DevCameraOcclusionMode ~= Enum.DevCameraOcclusionMode.Invisicam then
                pcall(function() LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam end)
            end
        end)
    else
        if camConn then camConn:Disconnect(); camConn = nil end
        if camOrigMode then
            pcall(function() LocalPlayer.DevCameraOcclusionMode = camOrigMode end)
            camOrigMode = nil
        end
    end
end

OnShutdown(function() SetCamNoclip(false) end)

Main:AddSection(T("sec_move"))
AddSetting(Main, "Noclip", "noclip_t", "noclip_d", SetNoclip)
AddSetting(Main, "CamNoclip", "camnoclip_t", "camnoclip_d", SetCamNoclip)

-- ==================== PRINCIPAL: PARKOUR POR CLIQUE ====================
local function SetupParkour()
    local pathfinder = game:GetService("PathfindingService")
    local binding = "DaphneParkour_" .. LocalPlayer.UserId
    local tool, current, enabled
    local selection = 0
    local UP, ZERO = Vector3.new(0, 1, 0), Vector3.zero
    local function flat(v) return Vector3.new(v.X, 0, v.Z) end

    local function message(key)
        if Active then Notify({Title = "Parkour", Content = T(key), Duration = 3}) end
    end

    local function clearPath(job)
        if job.blocked then job.blocked:Disconnect(); job.blocked = nil end
        if job.path then job.path:Destroy(); job.path = nil end
    end

    local function stop()
        selection += 1
        local job = current
        if not job then return end
        current = nil
        RunService:UnbindFromRenderStep(binding)
        clearPath(job)
        job.death:Disconnect()
        job.marker:Destroy()
        if job.hum.Parent and job.hum.Health > 0 then job.hum:Move(ZERO, false) end
    end

    -- A malha do Roblox nem sempre liga as plataformas de um obby.
    -- Procura apoios locais e testa o volume do avatar ao longo de cada arco.
    local function platformRoute(job, goal, finish, staged)
        local hum, root = job.hum, job.root
        local offset = goal - root.Position
        local floor = workspace:Raycast(root.Position, -UP * (job.feet + 1.5), job.params)
        if not floor then return end
        local start = floor.Instance
        local function usable(p)
            return p:IsA("Part") and p.Shape == Enum.PartType.Block and p.Anchored and p.CanCollide
                and p.CFrame.UpVector.Y > 0.999 and math.min(p.Size.X, p.Size.Z) >= 1.8
        end
        if not usable(start) then return end

        local g, speed = workspace.Gravity, hum.WalkSpeed
        if g <= 0 or speed <= 0 or not hum:GetStateEnabled(Enum.HumanoidStateType.Jumping) then return end
        local power = hum.UseJumpPower and hum.JumpPower or math.sqrt(2 * g * hum.JumpHeight)
        if power <= 0 then return end
        local radius = job.width * 0.4
        local volume = Vector3.new(radius * 2, job.height - 0.45, radius * 2)
        local center = UP * (volume.Y / 2 + 0.24)
        local casts = 0
        local function obstacle(a, b)
            local distance = (b-a).Magnitude
            if distance < 0.04 then return nil end
            if distance > 1023 then return {} end -- fora do alcance de um Blockcast
            casts += 1
            if casts % 90 == 0 then
                task.wait()
                if current ~= job then error("cancelled") end
            end
            return workspace:Blockcast(CFrame.new(a + center), volume, b-a, job.params)
        end
        local function edge(part, target, inset)
            local v = part.CFrame:PointToObjectSpace(target)
            local half = part.Size * 0.5
            local x, z = math.max(0, half.X-inset), math.max(0, half.Z-inset)
            return part.CFrame:PointToWorldSpace(Vector3.new(
                math.clamp(v.X,-x,x), half.Y, math.clamp(v.Z,-z,z)))
        end

        -- Tempos de subida e descida para a altura do próximo apoio.
        -- Em saltos verticais curtos, só avança sobre a borda após ganhar altura.
        local function arc(launch, landing, turns)
            local rise = landing.Y - launch.Y
            local disc = power*power - 2*g*rise
            if disc <= 0 or rise < -12 then return end
            local duration = (power + math.sqrt(disc)) / g
            local route = table.clone(turns)
            table.insert(route, landing)
            local length, prev = 0, launch
            for _, corner in ipairs(route) do
                length += flat(corner-prev).Magnitude
                prev = corner
            end
            local rate = speed * (#turns > 0 and 0.86 or 0.93)
            if length < 0.4 or length > rate * duration then return end
            local delay = 0
            if rise > 0.7 and #turns == 0 then
                local ascent = (power - math.sqrt(disc)) / g
                delay = math.max(0, ascent - math.max(0, length-2*radius-0.55)/rate)
                if delay + length/rate > duration then return end
            end
            local cursor, previous, segment = launch, launch, 1
            for i = 1, 12 do
                local t = duration * i / 12
                local travel = rate * (math.max(0,t-delay) - math.max(0,t-duration/12-delay))
                while travel > 0 and segment <= #route do
                    local v = flat(route[segment]-cursor)
                    if v.Magnitude <= travel then
                        cursor += v
                        travel -= v.Magnitude
                        segment += 1
                    else
                        cursor += v.Unit * travel
                        travel = 0
                    end
                end
                local point = cursor + UP * (power*t - g*t*t/2)
                if obstacle(previous, point) then return end
                previous = point
            end
            return {Position = landing, jump = true, turns = turns, delay = delay}
        end

        local function connect(node, p)
            local source = node.part
            local function attempt(a, b, turns)
                if (flat(b-a)).Magnitude > speed * (2*power/g + 0.5) then return end
                if obstacle(node.pos, a) or (p == finish and obstacle(b, goal)) then return end
                local jump = arc(a, b, turns)
                if jump then return {prev=node, part=p, pos=b, launch=a, jump=jump} end
            end
            local b = edge(p, node.pos, radius + 0.5)
            local a = edge(source, b, 0.78)
            b = edge(p, a, radius + 0.5)
            if b.Y - a.Y >= power*power/(2*g) or a.Y-b.Y > 12 then return end
            if flat(b-a).Magnitude > speed * (2*power/g + 0.55) then return end
            if source ~= p then
                local direct = attempt(a, b, {})
                if direct then return direct end
                -- Apoio sobre uma base larga: a projeção mais próxima pode ficar
                -- dentro do bloco. Saia ou aterrise além da borda que leva à meta.
                if b.Y < a.Y - 0.5 then
                    local dir = flat(goal-node.pos)
                    if dir.Magnitude > 0.1 then
                        local lip = edge(source,goal,0)
                        local exit = edge(p,lip + dir.Unit*(radius+0.65),radius+0.4)
                        local down = attempt(edge(source,lip,0.78),exit,{})
                        if down then return down end
                    end
                end
            elseif not obstacle(node.pos, goal) then
                return {prev=node, part=p, pos=goal}
            end

            -- Sair de baixo de uma plataforma sobreposta antes de saltar de volta.
            if b.Y > a.Y + 0.7 then
                for _, axis in ipairs({p.CFrame.RightVector, p.CFrame.LookVector}) do
                    for _, sign in ipairs({-1,1}) do
                        local side = axis * sign
                        local lip = edge(p, node.pos + side * (p.Size.Magnitude + 150), 0)
                        local takeoff = edge(source, lip + side * (radius + 0.55), 0.55)
                        local land = edge(p, takeoff, radius + 0.5)
                        if (takeoff-lip):Dot(side) > radius + 0.1 then
                            local climb = attempt(takeoff, land, {})
                            if climb then return climb end
                        end
                    end
                end
            end

            -- Contorno: passa por fora dos dois cantos da parede no mesmo pulo.
            local wallHit = obstacle(node.pos, p == finish and goal or b)
            local wall = wallHit and wallHit.Instance
            if not wall or wall == source or wall == p or not wall:IsA("BasePart")
                or not wall.Anchored or wall.CFrame.UpVector.Y < 0.999 then return end
            local cf = wall.CFrame
            local origin = cf:PointToObjectSpace(node.pos)
            local target = cf:PointToObjectSpace(p == finish and goal or b)
            for _, alongX in ipairs({true,false}) do
                local near = alongX and origin.X or origin.Z
                local far = alongX and target.X or target.Z
                if near * far < 0 then
                    local depth = (alongX and wall.Size.X or wall.Size.Z)/2 + radius + 0.22
                    local width = (alongX and wall.Size.Z or wall.Size.X)/2 + radius + 0.36
                    local function corner(d, w)
                        return cf:PointToWorldSpace(alongX and Vector3.new(d,0,w) or Vector3.new(w,0,d))
                    end
                    for _, sign in ipairs({-1,1}) do
                        local entry = corner(math.sign(near)*depth, sign*width)
                        local exit = corner(math.sign(far)*depth, sign*width)
                        local wrap = attempt(edge(source,entry,0.6), edge(p,exit,0.78), {entry,exit})
                        if wrap then return wrap end
                    end
                end
            end
        end

        local query = OverlapParams.new()
        query.FilterType = Enum.RaycastFilterType.Exclude
        query.FilterDescendantsInstances = {job.char}
        query.CollisionGroup = job.params.CollisionGroup
        query.RespectCanCollide = true
        local size = Vector3.new(math.abs(offset.X)+54, math.abs(offset.Y)+38, math.abs(offset.Z)+54)
        local parts = {}
        if finish and usable(finish) then table.insert(parts, finish) end
        for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(root.Position + offset/2), size, query)) do
            if p ~= start and p ~= finish and not job.passed[p] and usable(p) then
                table.insert(parts, p)
            end
        end
        if #parts == 0 then return end
        -- Um mesmo apoio pode ser alcançado por lados diferentes. A lista de
        -- visitados pertence à rota, não à busca inteira. Aceita desvios temporários.
        local function contains(node, p)
            while node do
                if node.part == p then return true end
                node = node.prev
            end
            return false
        end
        local function better(node, old)
            if not old or node.jumps ~= old.jumps then return not old or node.jumps > old.jumps end
            if math.abs(node.walk - old.walk) > 0.01 then return node.walk < old.walk end
            return node.remaining < old.remaining
        end
        local first = {part=start, pos=floor.Position, jumps=0, walk=0}
        local frontier = {first}
        local best, onward
        local work, initial = 0, (job.goal-floor.Position).Magnitude
        local exhausted = false
        local cache = {}
        -- Guarda alternativas por ponto de aterrissagem sem recalcular os arcos.
        local function transition(node, p)
            local byPos = cache[node.part]
            if not byPos then byPos = {}; cache[node.part] = byPos end
            local row = byPos[node.pos]
            if not row then row = {}; byPos[node.pos] = row end
            if row[p] == nil then
                local result = connect(node,p)
                row[p] = result or false
            end
            if not row[p] then return end
            local nextNode = table.clone(row[p])
            nextNode.prev = node
            return nextNode
        end

        -- Compara caminhos completos antes de escolher. Os orçamentos limitam
        -- trabalho por etapa, não a distância total nem a quantidade de etapas.
        while #frontier > 0 and current == job and not exhausted do
            local candidates, perPart = {}, {}
            for _, node in ipairs(frontier) do
                for _, p in ipairs(parts) do
                    work += 1
                    if work % 600 == 0 then
                        task.wait()
                        if current ~= job then return end
                    end
                    if casts >= 3600 or work > 44000 then exhausted = true; break end
                    if (p == finish or not contains(node,p)) and
                        not (job.failed[node.part] and job.failed[node.part][p]) then
                        local nextNode = transition(node, p)
                        if nextNode and nextNode.jump then
                            nextNode.jumps = node.jumps + 1
                            nextNode.walk = node.walk + (nextNode.launch-node.pos).Magnitude
                            nextNode.remaining = (job.goal-nextNode.pos).Magnitude
                            if p == finish then
                                nextNode.walk += (nextNode.pos-goal).Magnitude
                                nextNode.endPoint = goal
                                if better(nextNode,best) then best = nextNode end
                            else
                                if staged and nextNode.remaining < initial - 36 then
                                    nextNode.endPoint = nextNode.pos
                                    if better(nextNode,onward) then onward = nextNode end
                                end
                                table.insert(candidates, nextNode)
                            end
                        end
                    end
                end
                if exhausted then break end
            end
            table.sort(candidates, function(a,b)
                return a.remaining + a.walk * 0.2 < b.remaining + b.walk * 0.2
            end)
            frontier = {}
            for _, n in ipairs(candidates) do
                local kept = perPart[n.part] or 0
                if kept < 4 then
                    table.insert(frontier,n)
                    perPart[n.part] = kept+1
                    if #frontier == 48 then break end
                end
            end
        end
        if onward and better(onward,best) then best = onward end
        if not best then return end
        local result = {jumps=best.jumps, walk=best.walk, steps={{Position=best.endPoint}}}
        while best and best.jump do
            local jump = table.clone(best.jump)
            jump.from, jump.to = best.prev.part, best.part
            jump.origin, jump.destination = jump.from.CFrame, jump.to.CFrame
            table.insert(result.steps,1,jump)
            table.insert(result.steps,1,{Position=best.launch,launch=true})
            best = best.prev
        end
        return result
    end

    local function nativeRoute(job, goal)
        local path = pathfinder:CreatePath({
            AgentRadius = math.ceil(job.width/2), AgentHeight = math.ceil(job.height),
            AgentCanJump = job.hum:GetStateEnabled(Enum.HumanoidStateType.Jumping),
            AgentCanClimb = true, WaypointSpacing = 3,
        })
        job.path = path
        local ok = pcall(function() path:ComputeAsync(job.root.Position, goal + UP*0.5) end)
        if not ok or current ~= job or path.Status ~= Enum.PathStatus.Success then return end
        local points = path:GetWaypoints()
        if #points == 0 or (points[#points].Position-goal).Magnitude >= 3 then return end
        local steps, jumps, walk = {}, 0, 0
        for i = 2, #points do
            local pt = points[i]
            local jump = pt.Action == Enum.PathWaypointAction.Jump
            if jump then jumps += 1 else walk += (pt.Position-points[i-1].Position).Magnitude end
            table.insert(steps, {Position=pt.Position, jump=jump})
        end
        table.insert(steps,{Position=goal})
        return {steps=steps, jumps=jumps, walk=walk}
    end

    -- A posição marcada não muda. Em percursos longos, cada parada intermediária
    -- inicia uma nova busca com as plataformas que já entraram no mapa local.
    local function compute(job)
        if current ~= job then return end
        local start = job.root.Position - UP * job.feet
        local delta = job.goal-start
        local staged = delta.Magnitude > 192
        local goal, surface = job.goal, job.surface
        local alternatives = {}
        if staged then
            local center = start + delta.Unit * 144
            goal, surface = center, nil
            for _, length in ipairs({144,128,112,96,80,64,48}) do
                local probe = start + delta.Unit * length
                local hit = workspace:Raycast(probe + UP*36, -UP*72, job.params)
                if hit and hit.Normal.Y >= 0.55 and (hit.Position-job.goal).Magnitude < delta.Magnitude-24 then
                    if not surface then
                        goal, surface = hit.Position, hit.Instance
                    else
                        table.insert(alternatives,hit.Position)
                    end
                end
            end
        end
        local function tryRoute(planner, ...)
            local ok, route = pcall(planner, job, ...)
            if ok then return route end
            if current == job then warn("[daphne hub] Parkour", route) end
        end
        local parkour = tryRoute(platformRoute, goal, surface, staged)
        if current ~= job then return end
        local normal = surface and tryRoute(nativeRoute,goal)
        if current ~= job then return end
        -- Uma sondagem pode cair sobre um telhado inacessível. Tenta paradas
        -- mais próximas ou deixa a malha contornar o obstáculo até o destino.
        if staged and not parkour and not normal then
            table.insert(alternatives,job.goal)
            for _, point in ipairs(alternatives) do
                clearPath(job)
                normal = tryRoute(nativeRoute, point)
                if current ~= job then return end
                if normal then
                    staged = point ~= job.goal
                    break
                end
            end
        end
        -- Prioridade absoluta: mais saltos úteis. Menos caminhada só desempata.
        job.staged = staged
        if parkour and (not normal or parkour.jumps > normal.jumps or
            (parkour.jumps == normal.jumps and parkour.walk <= normal.walk)) then
            clearPath(job)
            return parkour.steps
        end
        if normal then
            local path = job.path
            job.blocked = path.Blocked:Connect(function(i)
                if job.path == path and i >= job.index+1 then job.replan = true end
            end)
            return normal.steps
        end
        clearPath(job)
    end

    local function fail()
        stop()
        message("parkour_none")
    end

    local function plan(job)
        clearPath(job)
        job.steps, job.index, job.replan, job.planning = nil, 1, false, true
        job.elapsed, job.stalled, job.best, job.air, job.settled = 0, 0, math.huge, nil, 0
        job.hum:Move(ZERO, false)
        task.defer(function()
            local ok, steps = pcall(compute, job)
            if current ~= job then return end
            if not ok then warn("[daphne hub] Parkour", steps) end
            if not ok or not steps then fail(); return end
            job.steps, job.planning = steps, false
        end)
    end

    -- Direção a cada quadro, após os controles normais. Mantém a física do jogo.
    local function move(dt)
        local job = current
        if not job then return end
        local hum, root = job.hum, job.root
        if not Active or not tool or tool.Parent ~= job.char or job.char ~= LocalPlayer.Character
            or not root.Parent or not hum.Parent or hum.Health <= 0 or hum.Sit then stop(); return end
        local grounded = hum.FloorMaterial ~= Enum.Material.Air
        job.elapsed += dt
        if job.planning or not job.steps then
            if job.elapsed > 8 then fail()
            elseif not job.planning and grounded then plan(job) end
            return
        end
        if (job.replan or job.stalled > 1.6) and grounded then
            if job.retries >= 3 then fail(); return end
            job.retries += 1
            local failed = job.steps[job.index]
            if failed.launch then failed = job.steps[job.index+1] end
            if failed and failed.from then
                job.failed[failed.from] = job.failed[failed.from] or {}
                job.failed[failed.from][failed.to] = true
            end
            plan(job)
            return
        end
        if job.stalled > 4 then fail(); return end
        local step = job.steps[job.index]
        -- Confere o próximo apoio antes de sair do chão. Um obstáculo novo
        -- ou uma peça deslocada não deve repetir a mesma tentativa em vão.
        if step.from and not job.air and (not step.to.CanCollide or
            step.to.CFrame ~= step.destination or step.from.CFrame ~= step.origin
            or not step.to:IsDescendantOf(workspace)) then
            job.replan = true
            hum:Move(ZERO,false)
            return
        end
        local feet = root.Position - UP*job.feet
        local delta = step.Position - feet
        local direction = flat(delta)
        local final = job.index == #job.steps
        local tolerance = (step.launch or final) and 0.12 or 0.78
        if direction.Magnitude <= tolerance and math.abs(delta.Y) <= (final and 0.8 or 1.55)
            and (grounded or not (step.turns or step.launch or final)) then
            if final then
                -- Confirma a chegada após frear para corrigir a inércia dos últimos passos.
                hum:Move(ZERO, false)
                job.settled = (job.settled or 0) + dt
                if job.settled >= 0.08 then
                    if job.staged then
                        job.retries = 0
                        plan(job)
                    else
                        stop()
                    end
                end
                return
            end
            if step.from then
                job.passed[step.from] = true
                job.retries = 0
            end
            job.index += 1
            job.best, job.stalled, job.air = math.huge, 0, nil
            if step.launch then hum:Move(ZERO, false) end
            return
        end
        job.settled = 0
        if step.jump and grounded and not job.air then
            hum.Jump = true
            job.air, job.turn, job.cleared = 0, 1, false
        end
        if step.turns and job.air then
            if not job.cleared and step.delay > 0 and (job.air < step.delay or delta.Y > 0.12) then
                direction = ZERO
            else
                job.cleared = true
                local corner = step.turns[job.turn]
                while corner and flat(corner-feet).Magnitude < 0.32 do
                    job.turn += 1
                    corner = step.turns[job.turn]
                end
                if corner then direction = flat(corner-feet) end
            end
            job.air += dt
        end
        if delta.Magnitude < job.best - 0.12 then
            job.best, job.stalled = delta.Magnitude, 0
        else
            job.stalled += dt
        end
        local brake = final and hum.WalkSpeed * 0.075 or (step.launch and 0.85 or 0.1)
        local scale = math.max(direction.Magnitude, hum.WalkSpeed * dt, brake, 0.1)
        hum:Move(direction / scale, false)
    end

    -- TouchTap e InputObject.Position já usam o mesmo espaço de tela da GUI.
    -- A câmera aplica a margem da barra superior exatamente uma vez.
    local function pickSurface(cam, point, params)
        local ray = cam:ScreenPointToRay(point.X, point.Y)
        -- O Roblox limita cada raio a 15 mil studs. Continue em trechos
        -- sobrepostos até o fim da geometria carregada, sem teto para o percurso.
        local length = 14900
        local hit = workspace:Raycast(ray.Origin, ray.Direction * length, params)
        if not hit then
            local ok, cf, size = pcall(workspace.GetBoundingBox, workspace)
            local extent = ok and (cf.Position-ray.Origin).Magnitude + size.Magnitude/2 or 0
            local terrain = workspace.Terrain
            if terrain then
                local limit = terrain.MaxExtents.Max
                local bounds = Vector3.new(limit.X,limit.Y,limit.Z) * 4
                extent = math.max(extent, ray.Origin.Magnitude + bounds.Magnitude)
            end
            local distance, ticket, count = length - 1, selection, 0
            while not hit and distance < extent do
                count += 1
                if count % 32 == 0 then
                    task.wait()
                    if ticket ~= selection or not Active then return end
                end
                local origin = ray.Origin + ray.Direction * distance
                hit = workspace:Raycast(origin, ray.Direction * length, params)
                distance += length - 1
            end
        end
        if not hit then return nil, "parkour_miss" end
        if hit.Normal.Y >= 0.55 then return hit end

        -- Se o toque acertou a lateral ou a face de baixo, testa o topo da
        -- própria peça. Não transfere o clique para uma plataforma vizinha.
        local part = hit.Instance
        if part == workspace.Terrain or not part:IsA("BasePart") then
            return nil, "parkour_surface"
        end
        local cf, size = part.CFrame, part.Size
        local top = cf.Position.Y + 0.5 * (math.abs(cf.RightVector.Y) * size.X
            + math.abs(cf.UpVector.Y) * size.Y + math.abs(cf.LookVector.Y) * size.Z)
        local probe = hit.Position
        local lateral = flat(hit.Normal)
        if lateral.Magnitude > 0.05 then
            probe -= lateral.Unit * math.min(0.35, size.X * 0.2, size.Z * 0.2)
        end
        local start = Vector3.new(probe.X, top + 0.25, probe.Z)
        local surface = workspace:Raycast(start, -UP * (top - probe.Y + 0.5), params)
        if not surface or surface.Instance ~= part or surface.Normal.Y < 0.55 then
            return nil, "parkour_surface"
        end
        return surface
    end

    local function target(point)
        local char, cam = LocalPlayer.Character, workspace.CurrentCamera
        if not Active or not char or not cam or not tool or tool.Parent ~= char then return end
        -- O fundo da janela pode deixar passar cliques mesmo sem um botão.
        if Window.Root.Visible then
            local origin, size = Window.Root.AbsolutePosition, Window.Root.AbsoluteSize
            if point.X >= origin.X and point.X <= origin.X + size.X
                and point.Y >= origin.Y and point.Y <= origin.Y + size.Y then return end
        end
        local hum, root = char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
        if not root or not hum or hum.Health <= 0 then return end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {char}
        params.RespectCanCollide = true
        params.CollisionGroup = root.CollisionGroup
        stop()
        local hit, problem = pickSurface(cam, point, params)
        if not hit then
            if problem then message(problem) end
            return
        end
        local goal = hit.Position
        local feet = hum.HipHeight + root.Size.Y / 2
        if hum.RigType == Enum.HumanoidRigType.R6 then
            local leg = char:FindFirstChild("Left Leg")
            feet += leg and leg.Size.Y or 2
        end
        local marker = Instance.new("Part")
        marker.Name = "DaphneDestination"
        marker.Shape, marker.Material = Enum.PartType.Cylinder, Enum.Material.Neon
        marker.Anchored, marker.CanCollide, marker.CanTouch, marker.CanQuery = true, false, false, false
        marker.Size, marker.Color = Vector3.new(0.04, 0.7, 0.7), CurrentTheme.Accent
        local normal = hit.Normal
        marker.CFrame = CFrame.fromMatrix(goal + normal*0.022, normal, Vector3.new(normal.Y,-normal.X,0).Unit)
        marker.Parent = workspace
        local job = {
            char=char, root=root, hum=hum, feet=feet, marker=marker,
            width=math.max(1,root.Size.X), height=math.max(3,feet+root.Size.Y),
            goal=goal, surface=hit.Instance, params=params, retries=0, elapsed=0,
            passed={}, failed={},
        }
        current = job
        job.death = hum.Died:Connect(function() if current == job then stop() end end)
        RunService:BindToRenderStep(binding, Enum.RenderPriority.Input.Value + 1, move)
    end

    local function removeTool()
        stop()
        local old = tool
        tool = nil
        if old then old:Destroy() end
    end

    local function give(equip)
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local bag = LocalPlayer:FindFirstChildOfClass("Backpack")
        if not Active or not hum or hum.Health <= 0 or not bag then
            if equip then message("parkour_wait") end
            return
        end
        if not tool or (tool.Parent ~= bag and tool.Parent ~= char) then
            removeTool()
            local item = Instance.new("Tool")
            item.Name, item.ToolTip = "Parkour", T("parkour_d")
            item.RequiresHandle, item.CanBeDropped, item.ManualActivationOnly = false, false, true
            item.Unequipped:Connect(function() if tool == item then stop() end end)
            item.Destroying:Connect(function() if tool == item then tool = nil; stop() end end)
            tool = item
            item.Parent = bag
        end
        if equip then
            if tool.Parent ~= char then hum:EquipTool(tool) end
            message("parkour_ready")
        end
    end

    local function enable()
        if not Active then return end
        if not enabled then
            enabled = true
            Track(UserInputService.InputBegan:Connect(function(input, processed)
                if processed or not tool or tool.Parent ~= LocalPlayer.Character then return end
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    target(input.Position)
                elseif current and (input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.A
                    or input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.D
                    or input.KeyCode == Enum.KeyCode.Space) then
                    stop()
                end
            end))
            Track(UserInputService.TouchTap:Connect(function(points, processed)
                if not processed and #points == 1 then target(points[1]) end
            end))
            Track(LocalPlayer.CharacterRemoving:Connect(removeTool))
            Track(LocalPlayer.CharacterAdded:Connect(function(char)
                char:WaitForChild("Humanoid", 10)
                LocalPlayer:WaitForChild("Backpack", 10)
                if Active and LocalPlayer.Character == char then give(false) end
            end))
        end
        give(true)
    end

    OnShutdown(removeTool)
    UIRefreshers.parkour = function() if tool then tool.ToolTip = T("parkour_d") end end
    Main:AddButton({Title=T("parkour_t"), Description=T("parkour_d"), Callback=enable})
    return stop
end
local StopParkour = SetupParkour()

-- ==================== PRINCIPAL: TELEPORTE ATÉ JOGADOR ====================
local function BuildTeleportUI(tab)
    local container = tab.Container
    local selected, rows = nil, {}
    local header = MakeText(container, T("sec_tp"), 15, Enum.Font.GothamBold, COL_TEXT,
        UDim2.new(), UDim2.new(1,0,0,26))
    header.LayoutOrder = 100

    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size, row.LayoutOrder, row.Parent = UDim2.new(1,0,0,48), 101, container
    local selector, border = MakeCard(row, 1, 48)
    selector.Size = UDim2.new(1,-115,1,0)
    selector.BackgroundTransparency = 0.17
    local function avatar(parent)
        local image = Instance.new("ImageLabel")
        image.Size = UDim2.fromOffset(32,32)
        image.Position = UDim2.new(0,8,0.5,-16)
        image.BackgroundColor3 = Color3.fromRGB(48,48,63)
        image.BorderSizePixel = 0
        image.Parent = parent
        Corner(image, UDim.new(1,0))
        return image
    end
    local function portrait(p)
        return "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=100&h=100"
    end
    local face = avatar(selector)
    local caption = MakeText(selector, "", 13, Enum.Font.GothamMedium, COL_TEXT,
        UDim2.fromOffset(12,0), UDim2.new(1,-42,1,0))
    local account = MakeText(selector, "", 11, Enum.Font.Gotham, COL_SUB,
        UDim2.fromOffset(48,24), UDim2.new(1,-76,0,17))
    local arrow = Instance.new("Frame")
    arrow.Size = UDim2.fromOffset(14,10)
    arrow.Position = UDim2.new(1,-23,0.5,-5)
    arrow.BackgroundTransparency, arrow.Parent = 1, selector
    for _, sign in ipairs({-1,1}) do
        local line = Instance.new("Frame")
        line.BorderSizePixel = 0
        line.BackgroundColor3 = COL_TEXT
        line.Size = UDim2.fromOffset(9,2)
        line.Position = UDim2.fromOffset(2 + 3*sign,4)
        line.Rotation, line.Parent = -42*sign, arrow
        Corner(line, UDim.new(1,0))
    end
    local pick = MakeTapOverlay(selector)
    pick.Name = "SelectPlayer"

    local action = MakeCard(row, 2, 48)
    action.Size, action.Position = UDim2.fromOffset(107,48), UDim2.new(1,-107,0,0)
    local actionText = MakeText(action, "", 13, Enum.Font.GothamBold, COL_TEXT,
        UDim2.fromOffset(3,0), UDim2.new(1,-6,1,0))
    actionText.TextXAlignment = Enum.TextXAlignment.Center
    local confirm = MakeTapOverlay(action)
    confirm.Name = "ConfirmTeleport"

    local panel = MakeCard(container, 102, 212)
    panel.Name, panel.Visible, panel.BackgroundTransparency = "PlayerPicker", false, 0.08
    local search = Instance.new("TextBox")
    search.Name = "PlayerSearch"
    search.BackgroundColor3 = Color3.fromRGB(45,45,59)
    search.BorderSizePixel, search.ClearTextOnFocus = 0, false
    search.Position, search.Size = UDim2.fromOffset(6,6), UDim2.new(1,-12,0,34)
    search.Text, search.TextColor3, search.PlaceholderColor3 = "", COL_TEXT, COL_SUB
    search.TextXAlignment = Enum.TextXAlignment.Left
    search.Font, search.TextSize, search.Parent = Enum.Font.Gotham, 13, panel
    Corner(search, UDim.new(0,7))
    local inset = Instance.new("UIPadding")
    inset.PaddingLeft, inset.PaddingRight, inset.Parent = UDim.new(0,10), UDim.new(0,48), search
    local count = MakeText(panel,"",12,Enum.Font.GothamMedium,COL_SUB,
        UDim2.new(1,-52,0,6), UDim2.fromOffset(36,34))
    count.TextXAlignment = Enum.TextXAlignment.Right
    count.ZIndex = 2

    local list = Instance.new("ScrollingFrame")
    list.Name, list.BackgroundTransparency, list.BorderSizePixel = "PlayerResults", 1, 0
    list.Position, list.Size = UDim2.fromOffset(6,46), UDim2.new(1,-12,1,-52)
    list.ScrollingDirection = Enum.ScrollingDirection.Y
    list.ElasticBehavior = Enum.ElasticBehavior.Never
    list.ScrollBarThickness, list.CanvasSize, list.Parent = 4, UDim2.new(), panel
    local layout = Instance.new("UIListLayout")
    layout.SortOrder, layout.Padding, layout.Parent = Enum.SortOrder.LayoutOrder, UDim.new(0,4), list
    local empty = MakeText(list, "", 13, Enum.Font.Gotham, COL_SUB, UDim2.new(), UDim2.new(1,0,0,44))
    empty.TextXAlignment = Enum.TextXAlignment.Center

    local function refresh()
        face.Visible, account.Visible = selected ~= nil, selected ~= nil
        if selected then
            face.Image = portrait(selected)
            caption.Text, account.Text = selected.DisplayName, "@"..selected.Name
            caption.Position, caption.Size = UDim2.fromOffset(48,5), UDim2.new(1,-76,0,20)
        else
            caption.Text = T("tp_select")
            caption.Position, caption.Size = UDim2.fromOffset(11,0), UDim2.new(1,-39,1,0)
        end
        arrow.Rotation = panel.Visible and 180 or 0
        border.Color = panel.Visible and CurrentTheme.Accent or COL_LINE
        action.BackgroundColor3 = Shade(CurrentTheme.Accent, selected and 0.35 or 0.68)
        action.BackgroundTransparency = 0.08
        actionText.Text = T("tp_button")
        actionText.TextSize = Lang == "es" and 11 or 13
        search.PlaceholderText = T("tp_search")
        count.TextColor3 = CurrentTheme.Accent
        list.ScrollBarImageColor3 = CurrentTheme.Accent
    end

    local function filter()
        local q = search.Text:lower():match("^%s*(.-)%s*$")
        local n = 0
        for _, item in ipairs(rows) do
            local match = item.key:find(q,1,true) ~= nil
            item.button.Visible = match
            if match then n += 1 end
        end
        count.Text = tostring(n)
        empty.Visible = n == 0
        empty.Text = T(#rows == 0 and "tp_none" or "tp_no_match")
        list.CanvasPosition = Vector2.new(0,0)
        list.CanvasSize = UDim2.fromOffset(0,math.max(1,n)*50-4)
        panel.Size = UDim2.new(1,0,0,52 + math.clamp(n,1,3)*50)
    end

    local function close()
        panel.Visible = false
        LockScroll(container, false)
        refresh()
    end

    local function rebuild(exclude)
        for _, item in ipairs(rows) do item.button:Destroy() end
        table.clear(rows)
        local players = Players:GetPlayers()
        table.sort(players, function(a,b)
            local x, y = a.DisplayName:lower(), b.DisplayName:lower()
            if x == y then return a.Name:lower() < b.Name:lower() end
            return x < y
        end)
        for _, p in ipairs(players) do
            if p ~= LocalPlayer and p ~= exclude then
                local b = Instance.new("TextButton")
                b.Name, b.Text = "Player_"..p.UserId, ""
                b.Size, b.LayoutOrder = UDim2.new(1,-7,0,46), #rows+1
                b.BackgroundColor3 = p == selected and Shade(CurrentTheme.Accent,0.55) or Color3.fromRGB(37,37,49)
                b.BorderSizePixel, b.Parent = 0, list
                Corner(b, UDim.new(0,8))
                avatar(b).Image = portrait(p)
                MakeText(b,p.DisplayName,14,Enum.Font.GothamMedium,COL_TEXT,
                    UDim2.fromOffset(50,4),UDim2.new(1,-60,0,20))
                MakeText(b,"@"..p.Name,12,Enum.Font.Gotham,COL_SUB,
                    UDim2.fromOffset(50,24),UDim2.new(1,-60,0,17))
                table.insert(rows,{button=b,key=(p.DisplayName.." @"..p.Name):lower()})
                b.Activated:Connect(function()
                    if not Active or p.Parent ~= Players then return end
                    selected = p
                    close()
                end)
            end
        end
        filter()
    end

    Track(search:GetPropertyChangedSignal("Text"):Connect(filter))
    Track(pick.Activated:Connect(function()
        if panel.Visible then close(); return end
        search.Text, panel.Visible = "", true
        rebuild()
        refresh()
        task.defer(function()
            if Active and panel.Visible then
                container.CanvasPosition = Vector2.new(0, math.max(0,
                    container.AbsoluteCanvasSize.Y-container.AbsoluteWindowSize.Y))
            end
        end)
    end))
    Track(list.MouseEnter:Connect(function()
        if panel.Visible and list.AbsoluteCanvasSize.Y > list.AbsoluteWindowSize.Y then LockScroll(container,true) end
    end))
    Track(list.MouseLeave:Connect(function() LockScroll(container,false) end))
    local page = tab.Canvas or container
    Track(page:GetPropertyChangedSignal("Visible"):Connect(function()
        if not page.Visible and panel.Visible then close() end
    end))
    Track(confirm.Activated:Connect(function()
        local target = selected
        if not target or target.Parent ~= Players then
            Notify({Title=T("sec_tp"), Content=T("n_tp_none"), Duration=3})
            return
        end
        local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not (tRoot and myRoot) then
            Notify({Title=T("sec_tp"), Content=T("n_tp_fail"), Duration=3})
            return
        end
        close()
        StopParkour()
        myRoot.CFrame = tRoot.CFrame
        pcall(function()
            myRoot.AssemblyLinearVelocity = Vector3.zero
            myRoot.AssemblyAngularVelocity = Vector3.zero
        end)
        Notify({Title=T("sec_tp"), Content=T("n_tp_ok",target.DisplayName), Duration=3})
    end))
    Track(Players.PlayerAdded:Connect(function() if panel.Visible then rebuild() end end))
    Track(Players.PlayerRemoving:Connect(function(p)
        if selected == p then selected = nil; refresh() end
        if panel.Visible then rebuild(p) end
    end))
    UIRefreshers.tp = function()
        header.Text = T("sec_tp")
        refresh()
        if panel.Visible then filter() end
    end
    UIRefreshers.tpColor = function()
        refresh()
        if panel.Visible then rebuild() end
    end
    refresh()
end
BuildTeleportUI(Main)

-- ==================== ESP ====================
local ESPGui = Instance.new("ScreenGui")
OnShutdown(function() ESPGui:Destroy() end)
ESPGui.Name = "DaphneESP"
ESPGui.ResetOnSpawn = false
ESPGui.IgnoreGuiInset = true
ESPGui.DisplayOrder = 5
ESPGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Mount(ESPGui)

local Entries = {}
local ESPConn = nil
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
-- Projeta os oito cantos da caixa orientada, inclusive com a câmera inclinada.
local corners = {}
for x = -1, 1, 2 do
    for y = -1, 1, 2 do
        for z = -1, 1, 2 do
            table.insert(corners, Vector3.new(x, y, z) * 0.5)
        end
    end
end

local function ScreenBounds(cam, char, viewport)
    local cf, size = char:GetBoundingBox()
    local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
    for _, corner in ipairs(corners) do
        local p = cam:WorldToViewportPoint(cf * (size * corner))
        if p.Z <= 0.01 then return nil end
        left, top = math.min(left, p.X), math.min(top, p.Y)
        right, bottom = math.max(right, p.X), math.max(bottom, p.Y)
    end
    if right < 0 or bottom < 0 or left > viewport.X or top > viewport.Y then return nil end
    local x, y = math.floor(left), math.floor(top)
    return x, y, math.max(2, math.ceil(right) - x), math.max(2, math.ceil(bottom) - y)
end

local function MakeLabel(textSize, anchorY)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamBold
    l.TextSize = textSize
    l.TextColor3 = WHITE
    l.TextStrokeColor3 = BLACK
    l.TextStrokeTransparency = 0.2
    l.AnchorPoint = Vector2.new(0.5, anchorY)
    l.Size = UDim2.fromOffset(200, textSize + 4)
    l.Text = ""
    l.Visible = false
    l.ZIndex = 3
    l.Parent = ESPGui
    return l
end

local function MakeBoxFrame(strokeColor, thickness, z)
    local f = Instance.new("Frame")
    f.BackgroundTransparency = 1
    f.BorderSizePixel = 0
    f.Visible = false
    f.ZIndex = z
    f.Parent = ESPGui
    local s = Instance.new("UIStroke")
    s.Color = strokeColor
    s.Thickness = thickness
    s.Parent = f
    return f
end

local function OutlineAlpha()
    return math.clamp(Settings.ESPOutlineThin, 0, 90) / 100
end

-- Highlight criado só quando necessário (economiza memória e o limite de 31 do Roblox)
local function EnsureHighlight(e)
    if e.hl then return e.hl end
    local hl = Instance.new("Highlight")
    hl.FillTransparency = 1
    hl.OutlineTransparency = OutlineAlpha()
    hl.OutlineColor = WHITE
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Enabled = false
    hl.Parent = ESPGui
    e.hl = hl
    return hl
end

local function DropHighlight(e)
    if e.hl then e.hl:Destroy(); e.hl = nil end
end

local function HideEntry(e)
    if not e.shown then return end
    e.shown = false
    e.boxOut.Visible = false
    e.box.Visible = false
    e.name.Visible = false
    e.dist.Visible = false
    e.arrow.Visible = false
end

local function ResolveEntry(e, rebuild)
    local char = e.plr.Character
    e.char = char
    e.hrp = char and char:FindFirstChild("HumanoidRootPart")
    e.head = char and char:FindFirstChild("Head")
    e.hum = char and char:FindFirstChildOfClass("Humanoid")

    if rebuild then DropHighlight(e) end

    if e.hum ~= e.connHum then
        if e.humConn then e.humConn:Disconnect(); e.humConn = nil end
        e.connHum = e.hum
        if e.hum then
            e.humConn = e.hum.Died:Connect(function()
                HideEntry(e)
                if e.hl then e.hl.Enabled = false end
            end)
        end
    end
end

local function AddEntry(plr)
    if plr == LocalPlayer or Entries[plr] then return end
    local e = {
        plr = plr,
        conns = {},
        boxOut = MakeBoxFrame(BLACK, 3, 1),
        box = MakeBoxFrame(WHITE, 1.2, 2),
        name = MakeLabel(13, 1),
        dist = MakeLabel(12, 0),
        arrow = MakeLabel(20, 1),
        hue = math.random(),
        shown = false,
        lastName = "", lastDist = "",
    }
    e.arrow.Text = "▼"
    e.arrow.Font = Enum.Font.Arial
    e.arrow.TextYAlignment = Enum.TextYAlignment.Bottom
    Entries[plr] = e

    local function onChar(char)
        task.spawn(function()
            char:WaitForChild("HumanoidRootPart", 15)
            char:WaitForChild("Head", 15)
            char:WaitForChild("Humanoid", 15)
            if Entries[plr] ~= e or plr.Character ~= char then return end
            ResolveEntry(e, true)
        end)
    end
    table.insert(e.conns, plr.CharacterAdded:Connect(onChar))
    table.insert(e.conns, plr.CharacterRemoving:Connect(function()
        HideEntry(e)
        DropHighlight(e)
        e.char, e.hrp, e.head, e.hum = nil, nil, nil, nil
    end))
    if plr.Character then onChar(plr.Character) end
end

local function RemoveEntry(plr)
    local e = Entries[plr]
    if not e then return end
    Entries[plr] = nil
    for _, c in ipairs(e.conns) do pcall(function() c:Disconnect() end) end
    if e.humConn then pcall(function() e.humConn:Disconnect() end) end
    pcall(function()
        e.boxOut:Destroy(); e.box:Destroy(); e.name:Destroy()
        e.dist:Destroy(); e.arrow:Destroy(); DropHighlight(e)
    end)
end

local function ForceRefreshAll()
    for _, e in pairs(Entries) do ResolveEntry(e, true) end
end

local function ESPUpdate(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local origin = myRoot and myRoot.Position or cam.CFrame.Position

    local sBox, sName, sDist, sArrow, sOut =
        Settings.ESPBox, Settings.ESPName, Settings.ESPDistance, Settings.ESPArrow, Settings.ESPOutline
    local metros = Settings.ESPDistUnit == "Meters"
    local drawAny = sBox or sName or sDist or sArrow
    local viewport = cam.ViewportSize

    for plr, e in pairs(Entries) do
        local char = plr.Character
        if e.char ~= char then
            ResolveEntry(e, true)
        elseif char and not (e.hrp and e.head and e.hum and e.hrp.Parent and e.head.Parent and e.hum.Parent == char) then
            ResolveEntry(e, false)
        end

        local hrp, head, hum = e.hrp, e.head, e.hum
        local alive = hrp and head and hum and hrp.Parent and head.Parent and hum.Health > 0

        if alive and sOut then
            local hl = EnsureHighlight(e)
            if hl.Adornee ~= char then hl.Adornee = char end
            if not hl.Enabled then hl.Enabled = true end
        elseif e.hl and e.hl.Enabled then
            e.hl.Enabled = false
        end

        if alive and drawAny then
            local x, y, fw, fh = ScreenBounds(cam, char, viewport)
            if x then
                local cxr = x + math.floor(fw * 0.5)
                local dist = (sDist or sArrow) and (origin - hrp.Position).Magnitude or 0

                e.shown = true

                if sBox then
                    local pos, size = UDim2.fromOffset(x, y), UDim2.fromOffset(fw, fh)
                    e.boxOut.Position, e.boxOut.Size = pos, size
                    e.box.Position, e.box.Size = pos, size
                end
                e.boxOut.Visible = sBox
                e.box.Visible = sBox

                local arrowH = 0
                if sArrow then
                    arrowH = math.clamp(math.floor(fh * 0.3), 12, 44)
                    local a = e.arrow
                    a.Size = UDim2.fromOffset(arrowH * 2, arrowH)
                    a.TextSize = arrowH
                    a.Position = UDim2.fromOffset(cxr, y - 1)
                    local t = 1 - math.clamp(dist / 300, 0, 1)
                    e.hue = (e.hue + dt * (0.15 + 3.85 * t * t)) % 1
                    a.TextColor3 = Color3.fromHSV(e.hue, 1, 1)
                end
                e.arrow.Visible = sArrow

                if sName then
                    local n = e.name
                    local dn = plr.DisplayName
                    if e.lastName ~= dn then e.lastName = dn; n.Text = dn end
                    n.Position = UDim2.fromOffset(cxr, y - 2 - arrowH)
                end
                e.name.Visible = sName

                if sDist then
                    local value = math.floor(dist * (metros and 2.8 or 1) + 0.5)
                    if e.lastDist ~= value or e.lastMeters ~= metros then
                        e.lastDist, e.lastMeters = value, metros
                        e.dist.Text = metros and string.format("%.1f m", value / 10)
                            or string.format("%d studs", value)
                    end
                    e.dist.Position = UDim2.fromOffset(cxr, y + fh + 2)
                end
                e.dist.Visible = sDist
            else
                HideEntry(e)
            end
        else
            HideEntry(e)
        end
    end
end

local function RefreshESP()
    local any = Settings.ESPBox or Settings.ESPName or Settings.ESPDistance
        or Settings.ESPArrow or Settings.ESPOutline
    if any and not ESPConn then
        ESPConn = RunService.RenderStepped:Connect(ESPUpdate)
    elseif not any and ESPConn then
        ESPConn:Disconnect()
        ESPConn = nil
    end
    if not any then
        for _, e in pairs(Entries) do HideEntry(e) end
    end
    if not Settings.ESPOutline then
        for _, e in pairs(Entries) do DropHighlight(e) end
    end
end

local function OnESPToggle(v)
    RefreshESP()
    if v then ForceRefreshAll() end
end

for _, plr in ipairs(Players:GetPlayers()) do AddEntry(plr) end
Track(Players.PlayerAdded:Connect(AddEntry))
Track(Players.PlayerRemoving:Connect(RemoveEntry))

OnShutdown(function()
    if ESPConn then ESPConn:Disconnect(); ESPConn = nil end
    for plr in pairs(Entries) do RemoveEntry(plr) end
end)

ESPTab:AddSection(T("tab_esp"))
AddSetting(ESPTab, "ESPBox", "esp_box_t", "esp_box_d", OnESPToggle)
AddSetting(ESPTab, "ESPName", "esp_name_t", "esp_name_d", OnESPToggle)
AddSetting(ESPTab, "ESPDistance", "esp_dist_t", "esp_dist_d", OnESPToggle)
Dropdowns.ESPDistUnit = ESPTab:AddDropdown("ESPDistUnit", {
    Title = T("esp_unit_t"),
    Values = { "Studs", "Meters" },
    Multi = false,
    Default = IndexOf({ "Studs", "Meters" }, Settings.ESPDistUnit) or 1,
    Callback = function(v)
        if not Active or (v ~= "Studs" and v ~= "Meters") then return end
        Settings.ESPDistUnit = v
        SaveConfig()
    end
})
AddSetting(ESPTab, "ESPArrow", "esp_arrow_t", "esp_arrow_d", OnESPToggle)
AddSetting(ESPTab, "ESPOutline", "esp_out_t", "esp_out_d", OnESPToggle)

-- Controle da espessura do contorno
local function SetOutline(v)
    if not Active or type(v) ~= "number" then return end
    v = math.clamp(math.floor(v + 0.5), 0, 90)
    if Settings.ESPOutlineThin ~= v then
        Settings.ESPOutlineThin = v
        SaveConfig()
        local a = OutlineAlpha()
        for _, e in pairs(Entries) do
            if e.hl then e.hl.OutlineTransparency = a end
        end
    end
end

local function BuildOutlineSlider(tab)
    if tab.Page then
        local slider = tab.Page:Slider({
            Title = T("esp_thin_t"), Desc = T("esp_thin_d"), Step = 1,
            Value = {Min = 0, Max = 90, Default = Settings.ESPOutlineThin},
            Callback = SetOutline,
        })
        OutlineSlider = {set = function(v) slider:Set(v) end}
        return true
    end
    local container = tab.Container
    if typeof(container) ~= "Instance" then return false end

    local MIN, MAX = 0, 90
    local card = MakeCard(container, 150, 72)

    MakeText(card, T("esp_thin_t"), 14, Enum.Font.GothamMedium, COL_TEXT,
        UDim2.fromOffset(12, 6), UDim2.new(1, -70, 0, 18))
    local valLbl = MakeText(card, "", 14, Enum.Font.GothamBold, COL_TEXT,
        UDim2.new(1, -58, 0, 6), UDim2.fromOffset(46, 18))
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    MakeText(card, T("esp_thin_d"), 11, Enum.Font.Gotham, COL_SUB,
        UDim2.fromOffset(12, 26), UDim2.new(1, -24, 0, 14))

    local track = Instance.new("Frame")
    track.BackgroundColor3 = Color3.fromRGB(80, 80, 100)
    track.BackgroundTransparency = 0.3
    track.BorderSizePixel = 0
    track.Position = UDim2.new(0, 14, 0, 54)
    track.Size = UDim2.new(1, -28, 0, 6)
    track.Parent = card
    Corner(track, UDim.new(1, 0))

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = Color3.fromRGB(190, 140, 255)
    fill.BorderSizePixel = 0
    fill.Size = UDim2.fromScale(0, 1)
    fill.Parent = track
    Corner(fill, UDim.new(1, 0))

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    knob.Size = UDim2.fromOffset(16, 16)
    knob.Position = UDim2.fromScale(0, 0.5)
    knob.ZIndex = 3
    knob.Parent = track
    Corner(knob, UDim.new(1, 0))

    local hit = Instance.new("TextButton")
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.AutoButtonColor = false
    hit.Position = UDim2.new(0, 0, 0, 42)
    hit.Size = UDim2.new(1, 0, 0, 30)
    hit.ZIndex = 10
    hit.Parent = card

    local function visual(v)
        local a = (v - MIN) / (MAX - MIN)
        fill.Size = UDim2.fromScale(a, 1)
        knob.Position = UDim2.fromScale(a, 0.5)
        valLbl.Text = tostring(v)
    end

    local function setValue(v)
        SetOutline(v)
        visual(Settings.ESPOutlineThin)
    end

    local dragging = false
    local function fromX(x)
        local w = track.AbsoluteSize.X
        if w <= 0 then return end
        local a = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
        setValue(MIN + a * (MAX - MIN))
    end

    Track(hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            LockScroll(container, true)
            fromX(input.Position.X)
        end
    end))
    Track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
            fromX(input.Position.X)
        end
    end))
    Track(UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            LockScroll(container, false)
        end
    end))

    visual(Settings.ESPOutlineThin)
    OutlineSlider = { set = function(v) setValue(v) end }
    return true
end

BuildOutlineSlider(ESPTab)

-- ==================== MISC: ANTI-SIT ====================
local antiSitCharConn, antiSitHumConn

local function ProtectHumanoid(hum)
    if antiSitHumConn then antiSitHumConn:Disconnect(); antiSitHumConn = nil end
    pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false) end)
    local function release()
        local seat = hum.SeatPart
        local weld = seat and seat:FindFirstChild("SeatWeld")
        if weld then weld:Destroy() end
        hum.Sit = false
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
    end
    if hum.Sit then release() end
    antiSitHumConn = hum:GetPropertyChangedSignal("Sit"):Connect(function()
        if Settings.AntiSit and hum.Sit then release() end
    end)
end

local function SetAntiSit(on)
    if on then
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then ProtectHumanoid(hum) end
        if not antiSitCharConn then
            antiSitCharConn = LocalPlayer.CharacterAdded:Connect(function(c)
                local h = c:WaitForChild("Humanoid", 10)
                if h and Settings.AntiSit and Active then ProtectHumanoid(h) end
            end)
        end
    else
        if antiSitCharConn then antiSitCharConn:Disconnect(); antiSitCharConn = nil end
        if antiSitHumConn then antiSitHumConn:Disconnect(); antiSitHumConn = nil end
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end) end
    end
end

OnShutdown(function() SetAntiSit(false) end)

-- ==================== MISC: FULLBRIGHT ====================
local FBProps = {
    Brightness = 2,
    ClockTime = 14,
    FogEnd = 1e6,
    GlobalShadows = false,
    Ambient = Color3.fromRGB(178, 178, 178),
    OutdoorAmbient = Color3.fromRGB(178, 178, 178),
}
local FBOrig, FBAtmos, FBConns = nil, nil, {}
local FBApplying = false

local function ApplyFullbright()
    if FBApplying then return end
    FBApplying = true
    for p, v in pairs(FBProps) do
        if Lighting[p] ~= v then pcall(function() Lighting[p] = v end) end
    end
    if FBAtmos then
        for atm in pairs(FBAtmos) do
            if atm.Parent then
                if atm.Density ~= 0 then atm.Density = 0 end
                if atm.Haze ~= 0 then atm.Haze = 0 end
            end
        end
    end
    FBApplying = false
end

local function SetFullbright(on)
    if on then
        if FBOrig then return end
        FBOrig, FBAtmos = {}, {}
        for p in pairs(FBProps) do FBOrig[p] = Lighting[p] end
        for _, c in ipairs(Lighting:GetChildren()) do
            if c:IsA("Atmosphere") then FBAtmos[c] = { Density = c.Density, Haze = c.Haze } end
        end
        ApplyFullbright()
        for p in pairs(FBProps) do
            table.insert(FBConns, Lighting:GetPropertyChangedSignal(p):Connect(function()
                if FBOrig and Lighting[p] ~= FBProps[p] then ApplyFullbright() end
            end))
        end
        for atm in pairs(FBAtmos) do
            for _, prop in ipairs({ "Density", "Haze" }) do
                table.insert(FBConns, atm:GetPropertyChangedSignal(prop):Connect(function()
                    if FBOrig then ApplyFullbright() end
                end))
            end
        end
    else
        if not FBOrig then return end
        for _, c in ipairs(FBConns) do c:Disconnect() end
        FBConns = {}
        for p, v in pairs(FBOrig) do pcall(function() Lighting[p] = v end) end
        for atm, v in pairs(FBAtmos or {}) do
            if atm.Parent then atm.Density = v.Density; atm.Haze = v.Haze end
        end
        FBOrig, FBAtmos = nil, nil
    end
end

OnShutdown(function() SetFullbright(false) end)

-- ==================== MISC: AUTO REJOIN ====================
local rejoining = false

local function DoRejoin()
    if rejoining or not Active or not Settings.AutoRejoin then return end
    rejoining = true
    Notify({ Title = "Auto Rejoin", Content = T("n_rejoin"), Duration = 6 })
    task.spawn(function()
        local attempt = 0
        while Active and Settings.AutoRejoin do
            attempt += 1
            pcall(function()
                if attempt % 3 == 0 or #Players:GetPlayers() <= 1 then
                    TeleportService:Teleport(game.PlaceId, LocalPlayer)
                else
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
                end
            end)
            task.wait(6)
        end
        rejoining = false
    end)
end

local function SetupRejoinWatch()
    task.spawn(function()
        pcall(function()
            local gui = CoreGui:WaitForChild("RobloxPromptGui", 15)
            local overlay = gui and gui:WaitForChild("promptOverlay", 15)
            if overlay and Active then
                Track(overlay.ChildAdded:Connect(function(child)
                    if child.Name == "ErrorPrompt" then DoRejoin() end
                end))
            end
        end)
    end)
    pcall(function()
        Track(GuiService.ErrorMessageChanged:Connect(function()
            local msg = ""
            pcall(function() msg = GuiService:GetErrorMessage() end)
            if msg ~= "" then DoRejoin() end
        end))
    end)
end

SetupRejoinWatch()

MiscTab:AddSection(T("tab_misc"))
AddSetting(MiscTab, "Fullbright", "fb_t", "fb_d", SetFullbright)
AddSetting(MiscTab, "AntiSit", "antisit_t", "antisit_d", SetAntiSit)
AddSetting(MiscTab, "AutoRejoin", "rejoin_t", "rejoin_d", nil)

-- ==================== TEMAS ====================
local ThemeBars = {}

local function SetBarSelected(name)
    for n, b in pairs(ThemeBars) do
        local sel = (n == name)
        b.stroke.Color = sel and Color3.new(1, 1, 1) or Color3.fromRGB(120, 120, 140)
        b.stroke.Thickness = sel and 2 or 1
        b.stroke.Transparency = sel and 0 or 0.55
        b.label.Text = sel and ("✓  " .. n) or n
    end
end

local function SetBarImages(name, wall, btn)
    local b = ThemeBars[name]
    if not b then return end
    if wall then b.wall.Image = wall end
    if btn then b.ball.Image = btn end
end

local Loading = {}
local function UpdateImages(name, wall, btn)
    if not Active then return end
    SetBarImages(name, wall, btn)
    if name ~= CurrentThemeName then return end
    Window.Wallpaper.Image = wall or ""
    MinimizerBtnObj.Image = btn or ""
    MinimizerBtnObj.BackgroundTransparency = btn and 1 or 0
    MinimizerBtnObj.Initial.Visible = not btn
end

local function FetchTheme(name)
    if not Active or Loading[name] then return end
    local data = ActiveThemes[name]
    Loading[name] = true
    local success, wall, btn = pcall(LoadThemeImages, data)
    Loading[name] = nil
    if not Active then return end
    if not success then
        warn("[daphne hub] Tema", name, wall)
        wall, btn = nil, nil
    end
    UpdateImages(name, wall, btn)
    if not (wall and btn) and name == CurrentThemeName then
        Notify({ Title = T("n_partial_t"), Content = T("n_partial_c", name), Duration = 5 })
    end
end

local function ApplyTheme(name)
    if not Active then return end
    local data = ActiveThemes[name]
    if not data then return end
    local changed = CurrentThemeName ~= name
    CurrentThemeName, CurrentTheme, Config.theme = name, data, name
    Window:RefreshTheme()
    SetBarSelected(name)
    if UIRefreshers.tpColor then UIRefreshers.tpColor() end
    MinimizerOutline.Color = data.BorderColor
    local wall, btn = ImageCache[data.WallpaperFile], ImageCache[data.ButtonFile]
    UpdateImages(name, wall, btn)
    if not (wall and btn) then task.spawn(FetchTheme, name) end
    if changed then
        SaveConfig()
        local quote = (not IsSpecial) and RandomQuote(name) or nil
        Notify({Title = quote and name or T("n_theme_t"), Content = quote or T("n_theme_c", name), Duration = 4})
    end
end

local function BuildThemeBars(tab)
    local container = tab.Container
    if typeof(container) ~= "Instance" then return false end

    for i, name in ipairs(ActiveOrder) do
        local data = ActiveThemes[name]

        local bar = Instance.new("Frame")
        bar.Name = "ThemeBar_" .. name
        bar.Size = UDim2.new(1, 0, 0, 64)
        bar.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
        bar.BorderSizePixel = 0
        bar.LayoutOrder = 100 + i
        bar.Parent = container
        Corner(bar, UDim.new(0, 12))

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(120, 120, 140)
        stroke.Thickness = 1
        stroke.Transparency = 0.55
        stroke.Parent = bar

        local wall = Instance.new("ImageLabel")
        wall.Name = "Wall"
        wall.BackgroundTransparency = 1
        wall.Size = UDim2.fromScale(1, 1)
        wall.ScaleType = Enum.ScaleType.Crop
        wall.Image = ImageCache[data.WallpaperFile] or ""
        wall.ZIndex = 1
        wall.Parent = bar
        Corner(wall, UDim.new(0, 12))

        local shade = Instance.new("Frame")
        shade.BackgroundColor3 = Color3.new(0, 0, 0)
        shade.BorderSizePixel = 0
        shade.Size = UDim2.fromScale(1, 1)
        shade.ZIndex = 2
        shade.Parent = bar
        Corner(shade, UDim.new(0, 12))
        local grad = Instance.new("UIGradient")
        grad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.3),
            NumberSequenceKeypoint.new(0.6, 0.75),
            NumberSequenceKeypoint.new(1, 1),
        })
        grad.Parent = shade

        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Position = UDim2.fromOffset(16, 0)
        label.Size = UDim2.new(1, -90, 1, 0)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 16
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextColor3 = Color3.new(1, 1, 1)
        label.TextStrokeColor3 = Color3.new(0, 0, 0)
        label.TextStrokeTransparency = 0.4
        label.Text = name
        label.ZIndex = 3
        label.Parent = bar

        local ball = Instance.new("ImageLabel")
        ball.Name = "Ball"
        ball.AnchorPoint = Vector2.new(1, 0.5)
        ball.Position = UDim2.new(1, -12, 0.5, 0)
        ball.Size = UDim2.fromOffset(44, 44)
        ball.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
        ball.ScaleType = Enum.ScaleType.Crop
        ball.Image = ImageCache[data.ButtonFile] or ""
        ball.ZIndex = 3
        ball.Parent = bar
        Corner(ball, UDim.new(1, 0))
        local ballStroke = Instance.new("UIStroke")
        ballStroke.Color = data.BorderColor
        ballStroke.Thickness = 1.5
        ballStroke.Parent = ball

        local btn = MakeTapOverlay(bar)
        OnTap(btn, function() ApplyTheme(name) end)

        ThemeBars[name] = { bar = bar, wall = wall, ball = ball, label = label, stroke = stroke }
    end

    SetBarSelected(CurrentThemeName)

    local function reapply(img, asset)
        if asset and not img.IsLoaded then
            img.Image = ""
            task.defer(function()
                if img.Parent then img.Image = asset end
            end)
        end
    end
    local function RefreshBarVisuals()
        if not Active then return end
        for n, b in pairs(ThemeBars) do
            local d = ActiveThemes[n]
            reapply(b.wall, ImageCache[d.WallpaperFile])
            reapply(b.ball, ImageCache[d.ButtonFile])
        end
    end
    local visiblePage = tab.Canvas or container
    Track(visiblePage:GetPropertyChangedSignal("Visible"):Connect(function()
        if visiblePage.Visible then task.delay(0.1, RefreshBarVisuals) end
    end))
    task.delay(1, RefreshBarVisuals)
    return true
end

ThemesTab:AddParagraph({ Title = T("tab_themes"), Content = T("themes_p_c") })

if not BuildThemeBars(ThemesTab) then
    for _, name in ipairs(ActiveOrder) do
        ThemesTab:AddButton({ Title = name, Callback = function() ApplyTheme(name) end })
    end
end

-- ==================== CONFIG ====================
ConfigTab:AddParagraph({ Title = T("cfg_p_t"), Content = T("cfg_p_c") })

ConfigTab:AddButton({
    Title = T("cfg_reset_t"),
    Description = T("cfg_reset_d"),
    Callback = function()
        if not Active then return end
        for key, t in pairs(Toggles) do
            pcall(function() t:SetValue(Defaults[key]) end)
        end
        pcall(function() Dropdowns.ESPDistUnit:SetValue(Defaults.ESPDistUnit) end)
        if OutlineSlider then pcall(OutlineSlider.set, Defaults.ESPOutlineThin) end
        ApplyTheme(DefaultThemeName)
        Notify({ Title = T("n_cfg_t"), Content = T("n_cfg_c"), Duration = 3 })
    end
})

ConfigTab:AddSection(T("lang_sec"))

local function BuildLangBars(tab)
    local container = tab.Container
    if typeof(container) ~= "Instance" then return false end

    for i, code in ipairs(LangOrder) do
        local bar, stroke = MakeCard(container, 200 + i, 44)
        local label = MakeText(bar, LangNames[code], 15, Enum.Font.GothamBold, COL_TEXT,
            UDim2.fromOffset(16, 0), UDim2.new(1, -32, 1, 0))
        local btn = MakeTapOverlay(bar)
        OnTap(btn, function() ApplyLanguage(code) end)
        LangBars[code] = { stroke = stroke, label = label }
    end
    SetLangSelected()
    return true
end

if not BuildLangBars(ConfigTab) then
    for _, code in ipairs(LangOrder) do
        ConfigTab:AddButton({ Title = LangNames[code], Callback = function() ApplyLanguage(code) end })
    end
end

Window:RefreshTheme()
Window:SelectTab(1)

-- A janela já está pronta. Falhas de rede afetam apenas a decoração.
task.defer(function()
    if not Active then return end
    local first = CurrentThemeName
    FetchTheme(first)
    for _, name in ipairs(ActiveOrder) do
        if not Active then return end
        if name ~= first then
            FetchTheme(name)
            task.wait()
        end
    end
end)

-- ==================== FRASE INICIAL ====================
if not IsSpecial then
    local quote = RandomQuote(CurrentThemeName)
    if quote then
        Notify({ Title = CurrentThemeName, Content = quote, Duration = 5 })
    end
end

-- aplica os estados salvos que dependem de efeitos (Anti-Sit liga por padrão)
if Settings.AntiSit then SetAntiSit(true) end
if Settings.Fullbright then SetFullbright(true) end
if Settings.ESPBox or Settings.ESPName or Settings.ESPDistance or Settings.ESPArrow or Settings.ESPOutline then
    RefreshESP()
end

end)

if not ok then
    if cleanupOnError then pcall(cleanupOnError) end
    genv._DaphneHubLoaded = false
    if BuildWindUI then
        warn("[daphne hub] WindUI indisponível, usando a interface local:", err)
        return RunDaphne(nil)
    end
    warn("[daphne hub] ERRO:", err)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "daphne hub - ERRO",
            Text = tostring(err),
            Duration = 8
        })
    end)
end
end

--[==[
WindUI incorporado a partir de https://github.com/Footagesus/WindUI/tree/1.6.66 (dist/main.lua).
O arquivo oficial desta tag identifica a compilação como 1.6.65.
Adaptações locais: ícones Lucide incluídos, componentes não usados removidos,
imagens gerenciadas pelo hub, fechamento e desconexão integrados.

WindUI
MIT License

Copyright (c) 2026 Footages

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

Ícones de https://github.com/Footagesus/Icons (lucide/dist/Icons.lua)
MIT License

Copyright (c) 2025 Footages

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

ISC License

Copyright (c) 2026 Lucide Icons and Contributors

Permission to use, copy, modify, and/or distribute this software for any
purpose with or without fee is hereby granted, provided that the above
copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

---

The following Lucide icons are derived from the Feather project:

airplay, alert-circle, alert-octagon, alert-triangle, aperture, arrow-down-circle, arrow-down-left, arrow-down-right, arrow-down, arrow-left-circle, arrow-left, arrow-right-circle, arrow-right, arrow-up-circle, arrow-up-left, arrow-up-right, arrow-up, at-sign, calendar, cast, check, chevron-down, chevron-left, chevron-right, chevron-up, chevrons-down, chevrons-left, chevrons-right, chevrons-up, circle, clipboard, clock, code, columns, command, compass, corner-down-left, corner-down-right, corner-left-down, corner-left-up, corner-right-down, corner-right-up, corner-up-left, corner-up-right, crosshair, database, divide-circle, divide-square, dollar-sign, download, external-link, feather, frown, hash, headphones, help-circle, info, italic, key, layout, life-buoy, link-2, link, loader, lock, log-in, log-out, maximize, meh, minimize, minimize-2, minus-circle, minus-square, minus, monitor, moon, more-horizontal, more-vertical, move, music, navigation-2, navigation, octagon, pause-circle, percent, plus-circle, plus-square, plus, power, radio, rss, search, server, share, shopping-bag, sidebar, smartphone, smile, square, table-2, tablet, target, terminal, trash-2, trash, triangle, tv, type, upload, x-circle, x-octagon, x-square, x, zoom-in, zoom-out

The MIT License (MIT) (for the icons listed above)

Copyright (c) 2013-present Cole Bemis

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

]==]
return RunDaphne(function(attach)
--[[
     _      ___         ____  ______
    | | /| / (_)__  ___/ / / / /  _/
    | |/ |/ / / _ \/ _  / /_/ // /
    |__/|__/_/_//_/\_,_/\____/___/

    v1.6.65  |  2026-07-01  |  Roblox UI Library for scripts

    To view the source code, see the `src/` folder on the official GitHub repository.

    Author: Footagesus (Footages, .ftgs, oftgs)
    Github: https://github.com/Footagesus/WindUI
    Discord: https://discord.gg/ftgs-development-hub-1300692552005189632
    License: MIT
]]

type ConfigType__DARKLUA_TYPE_a={
Object:Instance,
Camera:Instance?,
Interactive:boolean?,
Height:number?,
Focused:boolean,

Window:any,
WindUI:any,
Tab:any,
Parent:Instance,
}local a a={cache={}, load=function(b)if not a.cache[b]then a.cache[b]={c=a[b]()}end return a.cache[b].c end}do function a.a()

local b

local d={
New=nil,
Init=nil,
Shapes={
Circle={
Image="rbxassetid://111665032676235",
Rect=Rect.new(512,512,512,512),
Radius=512,
},
CircleOutline={
Image="rbxassetid://108556680453287",
Rect=Rect.new(512,512,512,512),
Radius=512,
},
CircleGlass={
Image="rbxassetid://95600044758841",
Rect=Rect.new(512,512,512,512),
Radius=512,
},

SquircleH={
Image="rbxassetid://125083578015333",
Rect=Rect.new(512,325,512,325),
Radius=325,
},
SquircleHOutline={
Image="rbxassetid://107043713170567",
Rect=Rect.new(512,325,512,325),
Radius=325,
},
SquircleHGlass={
Image="rbxassetid://84819521201001",
Rect=Rect.new(512,325,512,325),
Radius=325,
},
["SquircleH-TL-TR"]={
Image="rbxassetid://90680657206619",
Rect=Rect.new(807,512,807,512),
Radius=325,
AutoChange=false,
},
["SquircleH-BL-BR"]={
Image="rbxassetid://99216342056719",
Rect=Rect.new(0,512,0,512),
Radius=325,
AutoChange=false,
},

SquircleV={
Image="rbxassetid://124965260437653",
Rect=Rect.new(325,512,325,512),
Radius=325,
},
SquircleVOutline={
Image="rbxassetid://88808835404198",
Rect=Rect.new(325,512,325,512),
Radius=325,
},
SquircleVGlass={
Image="rbxassetid://124982801466667",
Rect=Rect.new(325,512,325,512),
Radius=325,
},

Squircle={
Image="rbxassetid://89641024074289",
Rect=Rect.new(460,460,460,460),
Radius=310,
},
SquircleOutline={
Image="rbxassetid://74029063732681",
Rect=Rect.new(512,512,512,512),
Radius=310,
},
SquircleGlass={
Image="rbxassetid://131126436897551",
Rect=Rect.new(512,512,512,512),
Radius=310,
},

["Squircle-TL-TR"]={
Image="rbxassetid://75712142040725",
Rect=Rect.new(512,512,512,512),
Radius=310,
AutoChange=false,
},
["Squircle-BL-BR"]={
Image="rbxassetid://83676684425544",
Rect=Rect.new(512,0,512,0),
Radius=310,
AutoChange=false,
},Square=
{
Image="rbxassetid://82909646051652",
Rect=Rect.new(512,512,512,512),
Radius=512,
AutoChange=false,
},
},
}

function d.Init(e,f)
b=f
return e.New
end

function d.New(e,f,g,h,i,j,l)
local m={
Radius=f or 0,
Type=g or"Circle",
GetRadius=nil,
GetType=nil,
SetRadius=nil,
SetType=nil,
}

local p={
["Glass-0.7"]="SquircleGlass",
["Glass-1"]="SquircleGlass",
["Glass-1.4"]="SquircleGlass",
["Squircle-Outline"]="SquircleOutline",
}

local function GetShape(r)
return d.Shapes[p[r]or r]or d.Shapes.Circle
end

local r=b.New(j and"ImageButton"or"ImageLabel",{
Image="",
ScaleType=l~=false and"Slice"or nil,
SliceCenter=m.Type~="Squircle"and Rect.new(512,512,512,512)or nil,
SliceScale=1,
ThemeTag=h and h.ThemeTag or nil,
BackgroundTransparency=1,
},i)

for u,v in next,h do
if not table.find({"ThemeTag"},u)then
r[u]=v
end
end

function m.SetRadius(u,v)
m.Radius=v
r.SliceScale=math.max(v/GetShape(m.Type).Radius,0.0001)
return m
end

function m.SetType(u,v)
m.Type=v
local x=GetShape(v)
r.Image=x.Image
r.SliceCenter=x.Rect
m:SetRadius(m.Radius)
return m
end

function m.GetRadius(u)
return m.Radius
end

function m.GetType(u)
return m.Type
end

m:SetRadius(f)
m:SetType(g)

b.AddSignal(r:GetPropertyChangedSignal"AbsoluteSize",function()
local u=GetShape(m.Type)
if u.AutoChange==false then
return
end

if string.find(m.Type,"Squircle")then
local v=string.find(m.Type,"Glass")and"Glass"or nil
local x=string.find(m.Type,"Outline")and"Outline"or nil

local z=math.round(r.AbsoluteSize.X/b.UIScale)
local A=math.round(r.AbsoluteSize.Y/b.UIScale)

local B=m.Radius~=0 and m.Radius or math.min(z,A)/2
local C=d.Shapes.Squircle.Radius/1024
local F=B/math.min(z,A)

local G

if z>A then
if F>=C then
G="SquircleH"..(x or v or"")
else
G="Squircle"..(x or v or"")
end
elseif z<A then
if F>=C then
G="SquircleV"..(x or v or"")
else
G="Squircle"..(x or v or"")
end
else
if F>=C then
G="Circle"..(x or v or"")
else
G="Squircle"..(x or v or"")
end
end

if G~=m:GetType()then
m:SetType(G)
end
end
end)

return r,m
end

return d end function a.b()

local b=(cloneref or clonereference or function(b)return b end)

local d={Icons={lucide={
["table"]="rbxassetid://109109148250737",
["x"]="rbxassetid://110786993356448",
["panda"]="rbxassetid://132509022802512",
["watch"]="rbxassetid://130544621618405",
["key"]="rbxassetid://96510194465420",
["log-out"]="rbxassetid://84895399304975",
["chevron-down"]="rbxassetid://134243273101015",
["user"]="rbxassetid://81589895647169",
["arrow-right"]="rbxassetid://113692007244654",
["triangle-alert"]="rbxassetid://125920361880643",
["move"]="rbxassetid://116138709011735",
["lock"]="rbxassetid://134724289526879",
["mouse-pointer-click"]="rbxassetid://107150227368485",
["search"]="rbxassetid://121018724060431",
["chevrons-up-down"]="rbxassetid://131833120209646",
["repeat"]="rbxassetid://121886242955173",
["type"]="rbxassetid://133543553793564",
["copy"]="rbxassetid://78979572434545",
["check"]="rbxassetid://93898873302694",
["code"]="rbxassetid://107380207681249",
["frown"]="rbxassetid://124407301067982",
["table-of-contents"]="rbxassetid://135044763275414",
["square-mouse-pointer"]="rbxassetid://76141850603920",
["toggle-right"]="rbxassetid://90411952142550",
["sliders-horizontal"]="rbxassetid://85538382643347",
["command"]="rbxassetid://93648221906330",
["text-cursor-input"]="rbxassetid://107551944047171",
["terminal"]="rbxassetid://106783148545356",
["palette"]="rbxassetid://86350350950064",
["expand"]="rbxassetid://137492887754537",
["minimize"]="rbxassetid://121304296213645",
["maximize"]="rbxassetid://76045941763188",
["minus"]="rbxassetid://118026365011536",
["info"]="rbxassetid://124560466474914",
["house"]="rbxassetid://98755624629571",
["eye"]="rbxassetid://100033680381365",
["layout-grid"]="rbxassetid://81344910161871",
["settings"]="rbxassetid://80758916183665",
["image"]="rbxassetid://112751259236831",
["chevron-right"]="rbxassetid://92473583511724",
["bell"]="rbxassetid://97392696311902",
["list"]="rbxassetid://113179976918783",
["paintbrush"]="rbxassetid://125572663700289",
["circle-user"]="rbxassetid://136220511671311",
}}}

local function parseIconString(e)
if type(e)=="string"then
local f=e:find":"
if f then
local g=e:sub(1,f-1)
local h=e:sub(f+1)
return g,h
end
end
return nil,e
end

function d.AddIcons(e,f)
if type(e)~="string"or type(f)~="table"then
error"AddIcons: packName must be string, iconsData must be table"
return
end

if not d.Icons[e]then
d.Icons[e]={
Icons={},
Spritesheets={}
}
end

for g,h in pairs(f)do
if type(h)=="number"or(type(h)=="string"and h:match"^rbxassetid://")then
local i=h
if type(h)=="number"then
i="rbxassetid://"..tostring(h)
end

d.Icons[e].Icons[g]={
Image=i,
ImageRectSize=Vector2.new(0,0),
ImageRectPosition=Vector2.new(0,0),
Parts=nil
}
d.Icons[e].Spritesheets[i]=i

elseif type(h)=="table"then
if h.Image and h.ImageRectSize and h.ImageRectPosition then
local i=h.Image
if type(i)=="number"then
i="rbxassetid://"..tostring(i)
end

d.Icons[e].Icons[g]={
Image=i,
ImageRectSize=h.ImageRectSize,
ImageRectPosition=h.ImageRectPosition,
Parts=h.Parts
}

if not d.Icons[e].Spritesheets[i]then
d.Icons[e].Spritesheets[i]=i
end
else
warn("AddIcons: Invalid spritesheet data format for icon '"..g.."'")
end
else
warn("AddIcons: Unsupported data type for icon '"..g.."': "..type(h))
end
end
end

function d.SetIconsType(e)
d.IconsType=e
end

local e
function d.Init(f,g)
d.New=f
d.IconThemeTag=g

e=f
return d
end

function d.Icon(f,g,h)
h=h~=false
local i,j=parseIconString(f)

local l=i or g or d.IconsType
local m=j

local p=d.Icons[l]

if p and p.Icons and p.Icons[m]then
return{
p.Spritesheets[tostring(p.Icons[m].Image)],
p.Icons[m],
}
elseif p and p[m]and string.find(p[m],"rbxassetid://")then
return h and{
p[m],
{ImageRectSize=Vector2.new(0,0),ImageRectPosition=Vector2.new(0,0)}
}or p[m]
end
return nil
end

function d.GetIcon(f,g)
return d.Icon(f,g,false)
end

function d.Icon2(f,g,h)
return d.Icon(f,g,true)
end

function d.Image(f)
local g={
Icon=f.Icon or nil,
Type=f.Type,
Colors=f.Colors or{(d.IconThemeTag or Color3.new(1,1,1)),Color3.new(1,1,1)},
Transparency=f.Transparency or{0,0},
Size=f.Size or UDim2.new(0,24,0,24),

IconFrame=nil,
}

local h={}
local i={}

for j,l in next,g.Colors do
h[j]={
ThemeTag=typeof(l)=="string"and l,
Color=typeof(l)=="Color3"and l,
}
end

for j,l in next,g.Transparency do
i[j]={
ThemeTag=typeof(l)=="string"and l,
Value=typeof(l)=="number"and l,
}
end

local j=d.Icon2(g.Icon,g.Type)
local l=typeof(j)=="string"and string.find(j,'rbxassetid://')

if d.New then
local m=e or d.New

local p=m("ImageLabel",{
Size=g.Size,
BackgroundTransparency=1,
ImageColor3=h[1].Color or nil,
ImageTransparency=i[1].Value or nil,
ThemeTag=h[1].ThemeTag and{
ImageColor3=h[1].ThemeTag,
ImageTransparency=i[1].ThemeTag,
},
Image=l and j or j[1],
ImageRectSize=l and nil or j[2].ImageRectSize,
ImageRectOffset=l and nil or j[2].ImageRectPosition,
})

if not l and j[2].Parts then
for r,u in next,j[2].Parts do
local v=d.Icon(u,g.Type)

m("ImageLabel",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
ImageColor3=h[1+r].Color or nil,
ImageTransparency=i[1+r].Value or nil,
ThemeTag=h[1+r].ThemeTag and{
ImageColor3=h[1+r].ThemeTag,
ImageTransparency=i[1+r].ThemeTag,
},
Image=v[1],
ImageRectSize=v[2].ImageRectSize,
ImageRectOffset=v[2].ImageRectPosition,
Parent=p,
})
end
end

g.IconFrame=p
else
local m=Instance.new"ImageLabel"
m.Size=g.Size
m.BackgroundTransparency=1
m.ImageColor3=h[1].Color
m.ImageTransparency=i[1].Value or nil
m.Image=l and j or j[1]
m.ImageRectSize=l and nil or j[2].ImageRectSize
m.ImageRectOffset=l and nil or j[2].ImageRectPosition

if not l and j[2].Parts then
for p,r in next,j[2].Parts do
local u=d.Icon(r,g.Type)

local v=Instance.New"ImageLabel"
v.Size=UDim2.new(1,0,1,0)
v.BackgroundTransparency=1
v.ImageColor3=h[1+p].Color
v.ImageTransparency=i[1+p].Value or nil
v.Image=u[1]
v.ImageRectSize=u[2].ImageRectSize
v.ImageRectOffset=u[2].ImageRectPosition
v.Parent=m
end
end

g.IconFrame=m
end

return g
end

return d end function a.c()
return function(b)
return{

Primary="Icon",

White=Color3.new(1,1,1),
Black=Color3.new(0,0,0),

Dialog="Accent",

Background="Accent",
BackgroundTransparency=0,
Hover="Text",

PanelBackground="White",
PanelBackgroundTransparency=0.95,

WindowBackground="Background",

WindowShadow="Black",

WindowTopbarTitle="Text",
WindowTopbarAuthor="Text",
WindowTopbarIcon="Icon",
WindowTopbarButtonIcon="Icon",

WindowSearchBarBackground="Dialog",

TabBackground="Hover",
TabBackgroundHover="Hover",
TabBackgroundHoverTransparency=0.97,
TabBackgroundActive="Hover",
TabBackgroundActiveTransparency=0.93,
TabText="Text",
TabTextTransparency=0.3,
TabTextTransparencyActive=0,
TabTitle="Text",
TabIcon="Icon",
TabIconTransparency=0.4,
TabIconTransparencyActive=0.1,
TabBorderTransparency=1,
TabBorderTransparencyActive=0.75,
TabBorder="White",

ElementBackground="Text",
ElementBackgroundTransparency=0.93,
ElementBackgroundHover=b:AddColor("ElementBackground","#ffffff",0.1),
ElementTitle="Text",
ElementDesc="Text",
ElementIcon="Icon",

PopupBackground="Background",
PopupBackgroundTransparency="BackgroundTransparency",
PopupTitle="Text",
PopupContent="Text",
PopupIcon="Icon",

DialogBackground="Dialog",
DialogBackgroundTransparency="BackgroundTransparency",
DialogTitle="Text",
DialogContent="Text",
DialogIcon="Icon",

Toggle="Button",
ToggleBar="White",

Checkbox="Primary",
CheckboxIcon="White",
CheckboxBorder="White",
CheckboxBorderTransparency=0.75,

SliderIcon="Icon",

Slider="Primary",
SliderThumb="White",
SliderIconFrom="SliderIcon",
SliderIconTo="SliderIcon",

ProgressBar="Primary",
ProgressBarTrack="Text",
ProgressBarTrackTransparency=0.9,
ProgressBarText="Text",

Tooltip=Color3.fromHex"4C4C4C",
TooltipText="White",
TooltipSecondary="Primary",
TooltipSecondaryText="White",

TabSectionIcon="Icon",

SectionIcon="Icon",

SectionExpandIcon="Icon",
SectionExpandIconTransparency=0.4,
SectionBox="Text",
SectionBoxTransparency=0.95,
SectionBoxBorder="White",
SectionBoxBorderTransparency=0.75,
SectionBoxBackground="Text",
SectionBoxBackgroundTransparency=0.97,

SearchBarBorder="White",
SearchBarBorderTransparency=0.75,

Notification="Background",
Notification2="White",
Notification2Transparency=0.92,
NotificationTitle="Text",
NotificationTitleTransparency=0,
NotificationContent="Text",
NotificationContentTransparency=0.4,
NotificationDuration="White",
NotificationDurationTransparency=0.95,
NotificationBorder="White",
NotificationBorderTransparency=0.75,

DropdownTabBorder="White",
DropdownTabBackground="ElementBackground",
DropdownBackground="Background",

LabelBackground="White",
LabelBackgroundTransparency=0.95,

ViewportBackground="ElementBackground",
ViewportBackgroundTransparency="ElementBackgroundTransparency",
}
end end function a.d()

local b=(cloneref or clonereference or function(b)
return b
end)

local d=b(game:GetService"RunService")
local e=b(game:GetService"UserInputService")
local f=b(game:GetService"TweenService")
local g=b(game:GetService"LocalizationService")
local h=b(game:GetService"HttpService")

local i=a.load'a'local j=

d.Heartbeat

local m=a.load'b'

m.SetIconsType"lucide"

local p

local r
r={
Font="rbxassetid://12187365364",
Localization=nil,
CanDraggable=true,
Theme=nil,
Themes=nil,
Icons=m,
Signals={},
Objects={},
LocalizationObjects={},
UIScale=1,
FontObjects={},
Language=string.match(g.SystemLocaleId,"^[a-z]+"),

DefaultProperties={
ScreenGui={
ResetOnSpawn=false,
ZIndexBehavior="Sibling",
},
CanvasGroup={
BorderSizePixel=0,
BackgroundColor3=Color3.new(1,1,1),
},
Frame={
BorderSizePixel=0,
BackgroundColor3=Color3.new(1,1,1),
},
TextLabel={
BackgroundColor3=Color3.new(1,1,1),
BorderSizePixel=0,
Text="",
RichText=true,
TextColor3=Color3.new(1,1,1),
TextSize=14,
},
TextButton={
BackgroundColor3=Color3.new(1,1,1),
BorderSizePixel=0,
Text="",
AutoButtonColor=false,
TextColor3=Color3.new(1,1,1),
TextSize=14,
},
TextBox={
BackgroundColor3=Color3.new(1,1,1),
BorderColor3=Color3.new(0,0,0),
ClearTextOnFocus=false,
Text="",
TextColor3=Color3.new(0,0,0),
TextSize=14,
},
ImageLabel={
BackgroundTransparency=1,
BackgroundColor3=Color3.new(1,1,1),
BorderSizePixel=0,
},
ImageButton={
BackgroundColor3=Color3.new(1,1,1),
BorderSizePixel=0,
AutoButtonColor=false,
},
UIListLayout={
SortOrder="LayoutOrder",
},
ScrollingFrame={
ScrollBarImageTransparency=1,
BorderSizePixel=0,
},
VideoFrame={
BorderSizePixel=0,
},
},
Colors={
Red="#e53935",
Orange="#f57c00",
Green="#43a047",
Blue="#039be5",
White="#ffffff",
Grey="#484848",
},
ThemeFallbacks=nil,

ThemeChangeCallbacks={},
}

function r.Init(u)
p=u

r.ThemeFallbacks=a.load'c'(r)

r.UIScale=u.UIScale

i:Init(r)
end

function r.AddSignal(u,v)
local x=u:Connect(v)
table.insert(r.Signals,x)
return x
end

function r.DisconnectAll()
for _, conn in ipairs(r.Signals) do conn:Disconnect() end
table.clear(r.Signals)
end

function r.SafeCallback(u,...)
if not u then
return
end

local v,x=pcall(u,...)
if not v then
if p and p.Window and p.Window.Debug then local
z, A=x:find":%d+: "

warn("[ WindUI: DEBUG Mode ] "..x)

return p:Notify{
Title="DEBUG Mode: Error",
Content=not A and x or x:sub(A+1),
Duration=8,
}
end
end
end

function r.Gradient(u,v)
if p and p.Gradient then
return p:Gradient(u,v)
end

local x={}
local z={}

for A,B in next,u do
local C=tonumber(A)
if C then
C=math.clamp(C/100,0,1)
table.insert(x,ColorSequenceKeypoint.new(C,B.Color))
table.insert(z,NumberSequenceKeypoint.new(C,B.Transparency or 0))
end
end

table.sort(x,function(A,B)
return A.Time<B.Time
end)
table.sort(z,function(A,B)
return A.Time<B.Time
end)

if#x<2 then
error"ColorSequence requires at least 2 keypoints"
end

local A={
Color=ColorSequence.new(x),
Transparency=NumberSequence.new(z),
}

if v then
for B,C in pairs(v)do
A[B]=C
end
end

return A
end

function r.SetTheme(u)
local v=r.Theme
r.Theme=u
r.UpdateTheme(nil,false)

for x,z in next,r.ThemeChangeCallbacks do
r.SafeCallback(z,u,v)
end
end

function r.AddFontObject(u)
table.insert(r.FontObjects,u)
r.UpdateFont(r.Font)
end

function r.UpdateFont(u)
r.Font=u
for v,x in next,r.FontObjects do
x.FontFace=Font.new(u,x.FontFace.Weight,x.FontFace.Style)
end
end

function r.GetThemeProperty(u,v)
local function getValue(x,z)
local A=z[x]

if A==nil then
return nil
end

if typeof(A)=="string"and string.sub(A,1,1)=="#"then
return Color3.fromHex(A)
end

if typeof(A)=="Color3"then
return A
end

if typeof(A)=="number"then
return A
end

if typeof(A)=="table"and A.Color and A.Transparency then
return A
end

if typeof(A)=="function"then
return A(z)
end

return A
end

local x=getValue(u,v)
if x~=nil then
if typeof(x)=="string"and string.sub(x,1,1)~="#"then
local z=r.GetThemeProperty(x,v)
if z~=nil then
return z
end
else
return x
end
end

local z=r.ThemeFallbacks[u]
if z~=nil then
if typeof(z)=="string"and string.sub(z,1,1)~="#"then
return r.GetThemeProperty(z,v)
else
return getValue(u,{[u]=z})
end
end

x=getValue(u,r.Themes.Dark)
if x~=nil then
if typeof(x)=="string"and string.sub(x,1,1)~="#"then
local A=r.GetThemeProperty(x,r.Themes.Dark)
if A~=nil then
return A
end
else
return x
end
end

if z~=nil then
if typeof(z)=="string"and string.sub(z,1,1)~="#"then
return r.GetThemeProperty(z,r.Themes.Dark)
else
return getValue(u,{[u]=z})
end
end

return nil
end

function r.AddThemeObject(u,v,x)
if r.Objects[u]then
for z,A in pairs(v)do
r.Objects[u].Properties[z]=A
end
else
r.Objects[u]={Object=u,Properties=v}
end

if not x then
r.UpdateTheme(u,false)
end
return u
end

function r.AddLangObject(u)
local v=r.LocalizationObjects[u]
if not v then
return
end

local x=v.Object

r.SetLangForObject(u)

return x
end

function r.UpdateTheme(u,v,x,z,A,B)
local function ApplyTheme(C)
for F,G in pairs(C.Properties or{})do
local H=r.GetThemeProperty(G,r.Theme)
if H~=nil then
if typeof(H)=="Color3"then
local J=C.Object:FindFirstChild"LibraryGradient"
if J then
J:Destroy()
end

if x then
r.Tween(
C.Object,
z or 0.2,
{[F]=H},
A or Enum.EasingStyle.Quint,
B or Enum.EasingDirection.Out
):Play()
elseif v then
r.Tween(C.Object,0.08,{[F]=H}):Play()
else
C.Object[F]=H
end
elseif typeof(H)=="table"and H.Color and H.Transparency then
C.Object[F]=Color3.new(1,1,1)

local J=C.Object:FindFirstChild"LibraryGradient"
if not J then
J=Instance.new"UIGradient"
J.Name="LibraryGradient"
J.Parent=C.Object
end

J.Color=H.Color
J.Transparency=H.Transparency

for L,M in pairs(H)do
if L~="Color"and L~="Transparency"and J[L]~=nil then
J[L]=M
end
end
elseif typeof(H)=="number"then
if x then
r.Tween(
C.Object,
z or 0.2,
{[F]=H},
A or Enum.EasingStyle.Quint,
B or Enum.EasingDirection.Out
):Play()
elseif v then
r.Tween(C.Object,0.08,{[F]=H}):Play()
else
C.Object[F]=H
end
end
else
local J=C.Object:FindFirstChild"LibraryGradient"
if J then
J:Destroy()
end
end
end
end

if u then
local C=r.Objects[u]
if C then
ApplyTheme(C)
end
else
for C,F in pairs(r.Objects)do
ApplyTheme(F)
end
end
end

function r.SetThemeTag(u,v,x,z,A)
r.AddThemeObject(u,v)
r.UpdateTheme(u,false,true,x,z,A)
end

function r.SetLangForObject(u)
if r.Localization and r.Localization.Enabled then
local v=r.LocalizationObjects[u]
if not v then
return
end

local x=v.Object
local z=v.TranslationId

local A=r.Localization.Translations[r.Language]
if A and A[z]then
x.Text=A[z]
else
local B=r.Localization
and r.Localization.Translations
and r.Localization.Translations.en
or nil
if B and B[z]then
x.Text=B[z]
else
x.Text="["..z.."]"
end
end
end
end

function r.ChangeTranslationKey(u,v,x)
if r.Localization and r.Localization.Enabled then
local z=string.match(x,"^"..r.Localization.Prefix.."(.+)")
if z then
for A,B in ipairs(r.LocalizationObjects)do
if B.Object==v then
B.TranslationId=z
r.SetLangForObject(A)
return
end
end

table.insert(r.LocalizationObjects,{
TranslationId=z,
Object=v,
})
r.SetLangForObject(#r.LocalizationObjects)
end
end
end

function r.UpdateLang(u)
if u then
r.Language=u
end

for v=1,#r.LocalizationObjects do
local x=r.LocalizationObjects[v]
if x.Object and x.Object.Parent~=nil then
r.SetLangForObject(v)
else
r.LocalizationObjects[v]=nil
end
end
end

function r.SetLanguage(u)
r.Language=u
r.UpdateLang()
end

function r.Icon(u,v)
return m.Icon2(u,nil,v~=false)
end

function r.AddIcons(u,v)
return m.AddIcons(u,v)
end

function r.New(u,v,x)
local z=Instance.new(u)

for A,B in next,r.DefaultProperties[u]or{}do
z[A]=B
end

for A,B in next,v or{}do
if A~="ThemeTag"then
z[A]=B
end
if r.Localization and r.Localization.Enabled and A=="Text"then
local C=string.match(B,"^"..r.Localization.Prefix.."(.+)")
if C then
local F=#r.LocalizationObjects+1
r.LocalizationObjects[F]={TranslationId=C,Object=z}

r.SetLangForObject(F)
end
end
end

for A,B in next,x or{}do
B.Parent=z
end

if v and v.ThemeTag then
r.AddThemeObject(z,v.ThemeTag)
end
if v and v.FontFace then
r.AddFontObject(z)
end
return z
end

function r.Tween(u,v,x,...)
return f:Create(u,TweenInfo.new(v,...),x)
end

function r.NewRoundFrame(u,v,x,z,A,B)
return i:New(u,v,x,z,A,nil)
end

local u=r.New local v=
r.Tween

function r.SetDraggable(x)
r.CanDraggable=x
end

function r.Drag(x,z,A)
local B=p.GenerateGUID()

local C
local F=false
local G,H
local J

local L={
CanDraggable=true,
}

if not z or typeof(z)~="table"then
z={x}
end

local function update(M)
if not F or not L.CanDraggable then
return
end

local N=M.Position-G
r.Tween(x,0.02,{
Position=UDim2.new(
H.X.Scale,
H.X.Offset+N.X,
H.Y.Scale,
H.Y.Offset+N.Y
),
}):Play()
end

for M,N in pairs(z)do
r.AddSignal(N.InputBegan,function(O)
if not L.CanDraggable or F then
return
end

if
O.UserInputType==Enum.UserInputType.MouseButton1
or O.UserInputType==Enum.UserInputType.Touch
then
if p and p.CurrentInput and p.CurrentInput~=B then
return
end

p.CurrentInput=B

F=true
J=O
C=N
G=O.Position
H=x.Position

if A and typeof(A)=="function"then
A(true,C)
end
end
end)
end

r.AddSignal(e.InputChanged,function(M)
if not F then
return
end
if p.CurrentInput and p.CurrentInput~=B then
return
end

if J.UserInputType==Enum.UserInputType.MouseButton1 then
if M.UserInputType==Enum.UserInputType.MouseMovement then
update(M)
end
elseif J.UserInputType==Enum.UserInputType.Touch then
if M==J then
update(M)
end
end
end)

r.AddSignal(e.InputEnded,function(M)
if not F or p.CurrentInput~=B then
return
end

if
M==J
or(
J.UserInputType==Enum.UserInputType.MouseButton1
and M.UserInputType==Enum.UserInputType.MouseButton1
)
then
p.CurrentInput=nil
F=false
J=nil
C=nil

if A and typeof(A)=="function"then
A(false,nil)
end
end
end)

function L.Set(M,N)
L.CanDraggable=N
end

return L
end

m.Init(u,"Icon")

function r.SanitizeFilename(x)
local z=x:match"([^/]+)$"or x

z=z:gsub("%.[^%.]+$","")

z=z:gsub("[^%w%-_]","_")

if#z>50 then
z=z:sub(1,50)
end

return z
end

function r.Image(x,z,A,B,C,F,G,H)
B=B or"Temp"
z=r.SanitizeFilename(z)

local J=u("Frame",{
Size=UDim2.new(0,0,0,0),
BackgroundTransparency=1,
},{
u("ImageLabel",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
ScaleType="Crop",
ThemeTag=(r.Icon(x)or G)and{
ImageColor3=F and(H or"Icon")or nil,
}or nil,
},{
u("UICorner",{
CornerRadius=UDim.new(0,A),
}),
}),
})
if r.Icon(x)then
J.ImageLabel:Destroy()

local L=m.Image{
Icon=x,
Size=UDim2.new(1,0,1,0),
Colors={
(F and(H or"Icon")or false),
"Button",
},
}.IconFrame
L.Parent=J

elseif x==""then
J.Visible=false
else
J.ImageLabel.Image=x
end

return J
end

function r.Color3ToHSB(x)
local z,A,B=x.R,x.G,x.B
local C=math.max(z,A,B)
local F=math.min(z,A,B)
local G=C-F

local H=0
if G~=0 then
if C==z then
H=(A-B)/G%6
elseif C==A then
H=(B-z)/G+2
else
H=(z-A)/G+4
end
H=H*60
else
H=0
end

local J=(C==0)and 0 or(G/C)
local L=C

return{
h=math.floor(H+0.5),
s=J,
b=L,
}
end

function r.GetPerceivedBrightness(x)
local z=x.R
local A=x.G
local B=x.B
return 0.299*z+0.587*A+0.114*B
end

function r.GetTextColorForHSB(x,z)
local A=r.Color3ToHSB(x)local
B, C, F=A.h, A.s, A.b
if r.GetPerceivedBrightness(x)>(z or 0.5)then
return Color3.fromHSV(B/360,0,0.05)
else
return Color3.fromHSV(B/360,0,0.98)
end
end

function r.GetAverageColor(x)
local z,A,B=0,0,0
local C=x.Color.Keypoints
for F,G in ipairs(C)do

z=z+G.Value.R
A=A+G.Value.G
B=B+G.Value.B
end
local F=#C
return Color3.new(z/F,A/F,B/F)
end

function r.GenerateUniqueID(x)
return h:GenerateGUID(false)
end

function r.OnThemeChange(x,z)
if typeof(z)~="function"then
return
end

local A=h:GenerateGUID(false)
r.ThemeChangeCallbacks[A]=z

return{
Disconnect=function()
r.ThemeChangeCallbacks[A]=nil
end,
}
end

function r.AddColor(x,z,A,B)
B=math.clamp(B or 1,0,1)
if typeof(A)=="string"then
A=Color3.fromHex(A)
end

return function(C)
local F
if typeof(z)=="string"and string.sub(z,1,1)~="#"then
F=r.GetThemeProperty(z,C)
elseif typeof(z)=="string"then
F=Color3.fromHex(z)
else
F=z
end

if not F or typeof(F)~="Color3"then
return nil
end

return Color3.new(
math.clamp(F.R+A.R*B,0,1),
math.clamp(F.G+A.G*B,0,1),
math.clamp(F.B+A.B*B,0,1)
)
end
end

function r.GetElementPosition(x,z,A,B)
if type(A)~="number"or A~=math.floor(A)then
return nil,1
end

local C=#z

if C==0 or A<1 or A>C then
return nil,2
end

local function isDelimiter(F)
if F==nil then
return true
end
local G=F.__type
return G=="Divider"or G=="Space"or G=="Section"
end

if isDelimiter(z[A])then
return nil,3
end

local function calculate(F,G)
if G==1 then
return"Squircle"
end
if F==1 then
return B and"SquircleH-TL-TR"or"Squircle-TL-TR"
end
if F==G then
return B and"SquircleH-BL-BR"or"Squircle-BL-BR"
end
return"Square"
end

local F=1
local G=0

for H=1,C do
local J=z[H]
if isDelimiter(J)then
if A>=F and A<=H-1 then
local L=A-F+1
return calculate(L,G)
end
F=H+1
G=0
else
G=G+1
end
end

if A>=F and A<=C then
local H=A-F+1
return calculate(H,G)
end

return nil,4
end

return r end function a.e()

local b={}

function b.New(d,e,f)
local g={
Enabled=e.Enabled or false,
Translations=e.Translations or{},
Prefix=e.Prefix or"loc:",
DefaultLanguage=e.DefaultLanguage or"en"
}

f.Localization=g

return g
end

return b end function a.f()
local b=a.load'd'
local d=b.New
local e=b.Tween

local f={
Size=UDim2.new(0,300,1,-156),
SizeLower=UDim2.new(0,300,1,-56),
UICorner=18,
UIPadding=14,

Holder=nil,
NotificationIndex=0,
Notifications={},
}

function f.Init(g)
local h={
Lower=false,
}

function h.SetLower(i)
h.Lower=i
h.Frame.Size=i and f.SizeLower or f.Size
end

h.Frame=d("Frame",{
Position=UDim2.new(1,-29,0,56),
AnchorPoint=Vector2.new(1,0),
Size=f.Size,
Parent=g,
BackgroundTransparency=1,

},{
d("UIListLayout",{
HorizontalAlignment="Center",
SortOrder="LayoutOrder",
VerticalAlignment="Bottom",
Padding=UDim.new(0,8),
}),
d("UIPadding",{
PaddingBottom=UDim.new(0,29),
}),
})
return h
end

function f.New(g)
local h={
Title=g.Title or"Notification",
Content=g.Content or nil,
Icon=g.Icon or nil,
IconThemed=g.IconThemed,
Background=g.Background,
BackgroundImageTransparency=g.BackgroundImageTransparency,
Duration=g.Duration or 5,
Buttons=g.Buttons or{},
CanClose=g.CanClose~=false,
UIElements={},
Closed=false,
}

f.NotificationIndex=f.NotificationIndex+1
f.Notifications[f.NotificationIndex]=h

local i

if h.Icon then

i=b.Image(
h.Icon,
h.Title..":"..h.Icon,
0,
g.Window,
"Notification",
h.IconThemed
)
i.Size=UDim2.new(0,26,0,26)
i.Position=UDim2.new(0,f.UIPadding,0,f.UIPadding)

end

local l
if h.CanClose then
l=d("ImageButton",{
Image=b.Icon"x"[1],
ImageRectSize=b.Icon"x"[2].ImageRectSize,
ImageRectOffset=b.Icon"x"[2].ImageRectPosition,
BackgroundTransparency=1,
Size=UDim2.new(0,16,0,16),
Position=UDim2.new(1,-f.UIPadding,0,f.UIPadding),
AnchorPoint=Vector2.new(1,0),
ThemeTag={
ImageColor3="Text",
},
ImageTransparency=0.4,
},{
d("TextButton",{
Size=UDim2.new(1,8,1,8),
BackgroundTransparency=1,
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
Text="",
}),
})
end

local m=b.NewRoundFrame(f.UICorner,"Squircle",{
Size=UDim2.new(0,0,1,0),
ThemeTag={
ImageTransparency="NotificationDurationTransparency",
ImageColor3="NotificationDuration",
},

})

local p=d("Frame",{
Size=UDim2.new(1,h.Icon and-28-f.UIPadding or 0,1,0),
Position=UDim2.new(1,0,0,0),
AnchorPoint=Vector2.new(1,0),
BackgroundTransparency=1,
AutomaticSize="Y",
},{
d("UIPadding",{
PaddingTop=UDim.new(0,f.UIPadding),
PaddingLeft=UDim.new(0,f.UIPadding),
PaddingRight=UDim.new(0,f.UIPadding),
PaddingBottom=UDim.new(0,f.UIPadding),
}),
d("TextLabel",{
AutomaticSize="Y",
Size=UDim2.new(1,-30-f.UIPadding,0,0),
TextWrapped=true,
TextXAlignment="Left",
RichText=true,
BackgroundTransparency=1,
TextSize=18,
ThemeTag={
TextColor3="NotificationTitle",
TextTransparency="NotificationTitleTransparency",
},
Text=h.Title,
FontFace=Font.new(b.Font,Enum.FontWeight.SemiBold),
}),
d("UIListLayout",{
Padding=UDim.new(0,f.UIPadding/3),
}),
})

if h.Content then
d("TextLabel",{
AutomaticSize="Y",
Size=UDim2.new(1,0,0,0),
TextWrapped=true,
TextXAlignment="Left",
RichText=true,
BackgroundTransparency=1,

TextSize=15,
ThemeTag={
TextColor3="NotificationContent",
TextTransparency="NotificationContentTransparency",
},
Text=h.Content,
FontFace=Font.new(b.Font,Enum.FontWeight.Medium),
Parent=p,
})
end

local r=b.NewRoundFrame(f.UICorner,"Squircle",{
Size=UDim2.new(1,0,0,0),
Position=UDim2.new(2,0,1,0),
AnchorPoint=Vector2.new(0,1),
AutomaticSize="Y",
ImageTransparency=0.05,
ThemeTag={
ImageColor3="Notification",
},

},{
b.NewRoundFrame(f.UICorner,"Squircle",{
Size=UDim2.new(1,0,1,0),
ThemeTag={
ImageColor3="Notification2",
ImageTransparency="Notification2Transparency",
},
}),
d("Frame",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
Name="DurationFrame",
},{

d("Frame",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
ClipsDescendants=true,
},{
m,
}),

}),
d("ImageLabel",{
Name="Background",
Image=h.Background,
BackgroundTransparency=1,
Size=UDim2.new(1,0,1,0),
ScaleType="Crop",
ImageTransparency=h.BackgroundImageTransparency,

},{
d("UICorner",{
CornerRadius=UDim.new(0,f.UICorner),
}),
}),

p,
i,
l,
})

local u=d("Frame",{
BackgroundTransparency=1,
Size=UDim2.new(1,0,0,0),
Parent=g.Holder,
},{
r,
})

function h.Close(v)
if not h.Closed then
h.Closed=true
e(
u,
0.45,
{Size=UDim2.new(1,0,0,-8)},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
e(r,0.55,{Position=UDim2.new(2,0,1,0)},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
task.wait(0.45)
u:Destroy()
end
end

task.spawn(function()
task.wait()
e(
u,
0.45,
{Size=UDim2.new(1,0,0,r.AbsoluteSize.Y)},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
e(r,0.45,{Position=UDim2.new(0,0,1,0)},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
if h.Duration then
m.Size=UDim2.new(0,r.DurationFrame.AbsoluteSize.X,1,0)
e(
r.DurationFrame.Frame,
h.Duration,
{Size=UDim2.new(0,0,1,0)},
Enum.EasingStyle.Linear,
Enum.EasingDirection.InOut
):Play()
task.wait(h.Duration)
h:Close()
end
end)

if l then
b.AddSignal(l.TextButton.MouseButton1Click,function()
h:Close()
end)
end

return h
end

return f end function a.m()

local aa={}

local ab=a.load'd'
local ac=ab.New
local ad=ab.Tween

function aa.New(ae,af,ag,ah,ai,aj,ak,al)
ah=ah or"Primary"
local am=al or(not ak and 10 or 999)
local an
if af and af~=""then
an=ac("ImageLabel",{
Image=ab.Icon(af)[1],
ImageRectSize=ab.Icon(af)[2].ImageRectSize,
ImageRectOffset=ab.Icon(af)[2].ImageRectPosition,
Size=UDim2.new(0,21,0,21),
BackgroundTransparency=1,
ImageColor3=ah=="White"and Color3.new(0,0,0)or nil,
ImageTransparency=ah=="White"and 0.4 or 0,
ThemeTag={
ImageColor3=ah~="White"and"Icon"or nil,
},
})
end

local ao=ac("TextButton",{
Size=UDim2.new(0,0,1,0),
AutomaticSize="X",
Parent=ai,
BackgroundTransparency=1,
},{
ab.NewRoundFrame(am,"Squircle",{
ThemeTag={
ImageColor3=ah~="White"and"Button"or nil,
},
ImageColor3=ah=="White"and Color3.new(1,1,1)or nil,
Size=UDim2.new(1,0,1,0),
Name="Squircle",
ImageTransparency=ah=="Primary"and 0 or ah=="White"and 0 or 0.9,
}),

ab.NewRoundFrame(am,"Squircle",{

ImageColor3=Color3.new(1,1,1),
Size=UDim2.new(1,0,1,0),
Name="Special",
ImageTransparency=ah=="Secondary"and 0.95 or 1,
}),

ab.NewRoundFrame(am,"Shadow-sm",{

ImageColor3=Color3.new(0,0,0),
Size=UDim2.new(1,3,1,3),
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
Name="Shadow",

ImageTransparency=1,
Visible=not ak,
}),

ab.NewRoundFrame(am,"SquircleGlass",{
ThemeTag={
ImageColor3="White",
},
Size=UDim2.new(1,1,1,1),

ImageTransparency=0.9,
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
Name="Outline",
},{

}),

ab.NewRoundFrame(am,"Squircle",{
Size=UDim2.new(1,0,1,0),
Name="Frame",
ThemeTag={
ImageColor3=ah~="White"and"Text"or nil,
},
ImageColor3=ah=="White"and Color3.new(0,0,0)or nil,
ImageTransparency=1,
},{
ac("UIPadding",{
PaddingLeft=UDim.new(0,16),
PaddingRight=UDim.new(0,16),
}),
ac("UIListLayout",{
FillDirection="Horizontal",
Padding=UDim.new(0,8),
VerticalAlignment="Center",
HorizontalAlignment="Center",
}),
an,
ac("TextLabel",{
BackgroundTransparency=1,
FontFace=Font.new(ab.Font,Enum.FontWeight.SemiBold),
Text=ae or"Button",
ThemeTag={
TextColor3=(ah~="Primary"and ah~="White")and"Text",
},
TextColor3=ah=="Primary"and Color3.new(1,1,1)
or ah=="White"and Color3.new(0,0,0)
or nil,
AutomaticSize="XY",
TextSize=18,
}),
}),
})

ab.AddSignal(ao.MouseEnter,function()
ad(ao.Frame,0.047,{ImageTransparency=0.95}):Play()
end)
ab.AddSignal(ao.MouseLeave,function()
ad(ao.Frame,0.047,{ImageTransparency=1}):Play()
end)
ab.AddSignal(ao.MouseButton1Click,function()
if aj then
aj:Close()()
end
if ag then
ab.SafeCallback(ag)
end
end)

return ao
end

return aa end function a.n()

local aa={}

local ab=a.load'd'
local ac=ab.New local ad=
ab.Tween

function aa.New(ae,af,ag,ah,ai,aj,ak,al,am)
ah=ah or"Input"
local an=ak or 10
local ao
if af and af~=""then
ao=ac("ImageLabel",{
Image=ab.Icon(af)[1],
ImageRectSize=ab.Icon(af)[2].ImageRectSize,
ImageRectOffset=ab.Icon(af)[2].ImageRectPosition,
Size=UDim2.new(0,21,0,21),
BackgroundTransparency=1,
ThemeTag={
ImageColor3="Icon",
},
})
end

local ap=ah=="Textarea"

local aq=ac("TextBox",{
BackgroundTransparency=1,
TextSize=17,
FontFace=Font.new(ab.Font,Enum.FontWeight.Regular),
Size=UDim2.new(1,ao and-29 or 0,1,0),
PlaceholderText=ae,
ClearTextOnFocus=al or false,
ClipsDescendants=true,
TextWrapped=ap,
MultiLine=ap,
TextXAlignment="Left",
TextYAlignment=ah~="Textarea"and"Center"or"Top",

ThemeTag={
PlaceholderColor3="PlaceholderText",
TextColor3="Text",
},
})

local ar=ac("Frame",{
Size=UDim2.new(1,0,0,42),
Parent=ag,
BackgroundTransparency=1,
},{
ac("Frame",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
},{
ab.NewRoundFrame(an,"Squircle",{
ThemeTag={
ImageColor3="Placeholder",
},
Size=UDim2.new(1,0,1,0),
ImageTransparency=0.85,
}),
not am and ab.NewRoundFrame(an-1,"SquircleGlass",{
ThemeTag={
ImageColor3="Outline",
},
Size=UDim2.new(1,1,1,1),
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
ImageTransparency=0.8,
})or nil,
ab.NewRoundFrame(an,"Squircle",{
Size=UDim2.new(1,0,1,0),
Name="Frame",
ThemeTag={
ImageColor3="LabelBackground",
ImageTransparency="LabelBackgroundTransparency",
},

},{
ac("UIPadding",{
PaddingTop=UDim.new(0,ah~="Textarea"and 0 or 12),
PaddingLeft=UDim.new(0,12),
PaddingRight=UDim.new(0,12),
PaddingBottom=UDim.new(0,ah~="Textarea"and 0 or 12),
}),
ac("UIListLayout",{
FillDirection="Horizontal",
Padding=UDim.new(0,8),
VerticalAlignment=ah~="Textarea"and"Center"or"Top",
HorizontalAlignment="Left",
}),
ao,
aq,
}),
}),
})

if aj then
ab.AddSignal(aq:GetPropertyChangedSignal"Text",function()
if ai then
ab.SafeCallback(ai,aq.Text)
end
end)
else
ab.AddSignal(aq.FocusLost,function()
if ai then
ab.SafeCallback(ai,aq.Text)
end
end)
end

return ar
end

return aa end function a.o()

local aa=a.load'd'
local ab=aa.New
local ac=aa.Tween

local ad={
Holder=nil,

Parent=nil,
}

function ad.Create(ae,af,ag,ah,ai)
local aj={
UICorner=28,
UIPadding=12,

Window=ag,
WindUI=ah,

UIElements={},
}

if ae then
aj.UIPadding=0
end
if ae then
aj.UICorner=26
end

af=af or"Dialog"

if not ae then
aj.UIElements.FullScreen=ab("Frame",{
ZIndex=999,
BackgroundTransparency=1,
BackgroundColor3=Color3.fromHex"#000000",
Size=UDim2.new(1,0,1,0),
Active=false,
Visible=false,
Parent=ad.Parent
or(ag and ag.UIElements and ag.UIElements.Main and ag.UIElements.Main.Main),
},{
ab("UICorner",{
CornerRadius=UDim.new(0,ag.UICorner),
}),
})
end

ab("ImageLabel",{
Image="rbxassetid://8992230677",
ThemeTag={
ImageColor3="WindowShadow",

},
ImageTransparency=1,
Size=UDim2.new(1,100,1,100),
Position=UDim2.new(0,-50,0,-50),
ScaleType="Slice",
SliceCenter=Rect.new(99,99,99,99),
BackgroundTransparency=1,
ZIndex=-999999999999999,
Name="Blur",
})

aj.UIElements.Main=ab("Frame",{
Size=UDim2.new(0,280,0,0),
ThemeTag={
BackgroundColor3=af.."Background",
},
AutomaticSize="Y",
BackgroundTransparency=1,
Visible=false,
ZIndex=99999,
},{
ab("UIPadding",{
PaddingTop=UDim.new(0,aj.UIPadding),
PaddingLeft=UDim.new(0,aj.UIPadding),
PaddingRight=UDim.new(0,aj.UIPadding),
PaddingBottom=UDim.new(0,aj.UIPadding),
}),
})

aj.UIElements.MainContainer=aa.NewRoundFrame(aj.UICorner,"Squircle",{
Visible=false,

ImageTransparency=ae and 0.15 or 0,
Parent=ai or aj.UIElements.FullScreen,
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
AutomaticSize="XY",
ThemeTag={
ImageColor3=af.."Background",
ImageTransparency=af.."BackgroundTransparency",
},
ZIndex=9999,
},{

aj.UIElements.Main,

})

function aj.Open(ak)
if not ae then
aj.UIElements.FullScreen.Visible=true
aj.UIElements.FullScreen.Active=true
end

task.spawn(function()
aj.UIElements.MainContainer.Visible=true

if not ae then
ac(aj.UIElements.FullScreen,0.1,{BackgroundTransparency=0.65}):Play()
end
ac(aj.UIElements.MainContainer,0.1,{ImageTransparency=0}):Play()

task.spawn(function()
task.wait(0.05)
aj.UIElements.Main.Visible=true
end)
end)
end
function aj.Close(ak)
if not ae then
ac(aj.UIElements.FullScreen,0.1,{BackgroundTransparency=1}):Play()
aj.UIElements.FullScreen.Active=false
task.spawn(function()
task.wait(0.1)
aj.UIElements.FullScreen.Visible=false
end)
end
aj.UIElements.Main.Visible=false

ac(aj.UIElements.MainContainer,0.1,{ImageTransparency=1}):Play()

task.spawn(function()
task.wait(0.1)
if not ae then
aj.UIElements.FullScreen:Destroy()
else
aj.UIElements.MainContainer:Destroy()
end
end)

return function()end
end

return aj
end

return ad end function a.q()

local aa=(cloneref or clonereference or function(aa)return aa end)

local function map(ab,ac,ad,ae,af)
return(ab-ac)*(af-ae)/(ad-ac)+ae
end

local function viewportPointToWorld(ab,ac)
local ad=aa(game:GetService"Workspace").CurrentCamera:ScreenPointToRay(ab.X,ab.Y)
return ad.Origin+ad.Direction*ac
end

local function getOffset()
local ab=aa(game:GetService"Workspace").CurrentCamera.ViewportSize.Y
return map(ab,0,2560,8,56)
end

return{viewportPointToWorld,getOffset}end function a.r()

local aa=(cloneref or clonereference or function(aa)return aa end)

local ab=a.load'd'
local ac=ab.New

local ad,ae=unpack(a.load'q')
local af=Instance.new("Folder",aa(game:GetService"Workspace").CurrentCamera)

local function createAcrylic()
local ag=ac("Part",{
Name="Body",
Color=Color3.new(0,0,0),
Material=Enum.Material.Glass,
Size=Vector3.new(1,1,0),
Anchored=true,
CanCollide=false,
Locked=true,
CastShadow=false,
Transparency=0.98,
},{
ac("SpecialMesh",{
MeshType=Enum.MeshType.Brick,
Offset=Vector3.new(0,0,-1E-6),
}),
})

return ag
end

local function createAcrylicBlur(ag)
local ah={}

ag=ag or 0.001
local ai={
topLeft=Vector2.new(),
topRight=Vector2.new(),
bottomRight=Vector2.new(),
}
local aj=createAcrylic()
aj.Parent=af

local function updatePositions(ak,al)
ai.topLeft=al
ai.topRight=al+Vector2.new(ak.X,0)
ai.bottomRight=al+ak
end

local function render()
local ak=aa(game:GetService"Workspace").CurrentCamera
if ak then
ak=ak.CFrame
end
local al=ak
if not al then
al=CFrame.new()
end

local am=al
local an=ai.topLeft
local ao=ai.topRight
local ap=ai.bottomRight

local aq=ad(an,ag)
local ar=ad(ao,ag)
local as=ad(ap,ag)

local at=(ar-aq).Magnitude
local au=(ar-as).Magnitude

aj.CFrame=
CFrame.fromMatrix((aq+as)/2,am.XVector,am.YVector,am.ZVector)
aj.Mesh.Scale=Vector3.new(at,au,0)
end

local function onChange(ak)
local al=ae()
local am=ak.AbsoluteSize-Vector2.new(al,al)
local an=ak.AbsolutePosition+Vector2.new(al/2,al/2)

updatePositions(am,an)
task.spawn(render)
end

local function renderOnChange()
local ak=aa(game:GetService"Workspace").CurrentCamera
if not ak then
return
end

table.insert(ah,ak:GetPropertyChangedSignal"CFrame":Connect(render))
table.insert(ah,ak:GetPropertyChangedSignal"ViewportSize":Connect(render))
table.insert(ah,ak:GetPropertyChangedSignal"FieldOfView":Connect(render))
task.spawn(render)
end

aj.Destroying:Connect(function()
for ak,al in ah do
pcall(function()
al:Disconnect()
end)
end
end)

renderOnChange()

return onChange,aj
end

return function(ag)
local ah={}
local ai,aj=createAcrylicBlur(ag)

local ak=ac("Frame",{
BackgroundTransparency=1,
Size=UDim2.fromScale(1,1),
})

ab.AddSignal(ak:GetPropertyChangedSignal"AbsolutePosition",function()
ai(ak)
end)

ab.AddSignal(ak:GetPropertyChangedSignal"AbsoluteSize",function()
ai(ak)
end)

ah.AddParent=function(al)
ab.AddSignal(al:GetPropertyChangedSignal"Visible",function()

end)
end

ah.SetVisibility=function(al)
aj.Transparency=al and 0.98 or 1
end

ah.Frame=ak
ah.Model=aj

return ah
end end function a.s()

local aa=a.load'd'
local ab=a.load'r'

local ac=aa.New

return function(ad)
local ae={}

ae.Frame=ac("Frame",{
Size=UDim2.fromScale(1,1),
BackgroundTransparency=1,
BackgroundColor3=Color3.fromRGB(255,255,255),
BorderSizePixel=0,
},{

ac("UICorner",{
CornerRadius=UDim.new(0,8),
}),

ac("Frame",{
BackgroundTransparency=1,
Size=UDim2.fromScale(1,1),
Name="Background",
ThemeTag={
BackgroundColor3="AcrylicMain",
},
},{
ac("UICorner",{
CornerRadius=UDim.new(0,8),
}),
}),

ac("Frame",{
BackgroundColor3=Color3.fromRGB(255,255,255),
BackgroundTransparency=1,
Size=UDim2.fromScale(1,1),
},{

}),

ac("ImageLabel",{
Image="rbxassetid://9968344105",
ImageTransparency=0.98,
ScaleType=Enum.ScaleType.Tile,
TileSize=UDim2.new(0,128,0,128),
Size=UDim2.fromScale(1,1),
BackgroundTransparency=1,
},{
ac("UICorner",{
CornerRadius=UDim.new(0,8),
}),
}),

ac("ImageLabel",{
Image="rbxassetid://9968344227",
ImageTransparency=0.9,
ScaleType=Enum.ScaleType.Tile,
TileSize=UDim2.new(0,128,0,128),
Size=UDim2.fromScale(1,1),
BackgroundTransparency=1,
ThemeTag={
ImageTransparency="AcrylicNoise",
},
},{
ac("UICorner",{
CornerRadius=UDim.new(0,8),
}),
}),

ac("Frame",{
BackgroundTransparency=1,
Size=UDim2.fromScale(1,1),
ZIndex=2,
},{

}),
})

local af

task.wait()
if ad.UseAcrylic then
af=ab()

af.Frame.Parent=ae.Frame
ae.Model=af.Model
ae.AddParent=af.AddParent
ae.SetVisibility=af.SetVisibility
end

return ae,af
end end function a.t()

local aa=(cloneref or clonereference or function(aa)return aa end)

local ab={
AcrylicBlur=a.load'r',

AcrylicPaint=a.load's',
}

function ab.init()
local ac=Instance.new"DepthOfFieldEffect"
ac.FarIntensity=0
ac.InFocusRadius=0.1
ac.NearIntensity=1

local ad={}

function ab.Enable()
for ae,af in pairs(ad)do
af.Enabled=false
end
ac.Parent=aa(game:GetService"Lighting")
end

function ab.Disable()
for ae,af in pairs(ad)do
af.Enabled=af.enabled
end
ac.Parent=nil
end

local function registerDefaults()
local function register(ae)
if ae:IsA"DepthOfFieldEffect"then
ad[ae]={enabled=ae.Enabled}
end
end

for ae,af in pairs(aa(game:GetService"Lighting"):GetChildren())do
register(af)
end

if aa(game:GetService"Workspace").CurrentCamera then
for ae,af in pairs(aa(game:GetService"Workspace").CurrentCamera:GetChildren())do
register(af)
end
end
end

registerDefaults()
ab.Enable()
end

return ab end function a.u()

local aa={}

local ab=a.load'd'
local ac=ab.New local ad=
ab.Tween

function aa.new(ae,af)
local ag={
Title=ae.Title or"Dialog",
Content=ae.Content,
Icon=ae.Icon,
IconThemed=ae.IconThemed,
Thumbnail=ae.Thumbnail,
Buttons=ae.Buttons,

IconSize=22,
}

local ah=a.load'o'
local ai=ah.Create(true,"Popup",ae.WindUI.Window,ae.WindUI,af)

local aj=200

local ak=430
if ag.Thumbnail and ag.Thumbnail.Image then
ak=430+(aj/2)
end

ai.UIElements.Main.AutomaticSize="Y"
ai.UIElements.Main.Size=UDim2.new(0,ak,0,0)

local al

if ag.Icon then
al=ab.Image(
ag.Icon,
ag.Title..":"..ag.Icon,
0,
ae.WindUI.Window,
"Popup",
true,
ae.IconThemed,
"PopupIcon"
)
al.Size=UDim2.new(0,ag.IconSize,0,ag.IconSize)
al.LayoutOrder=-1
end

local am=ac("TextLabel",{
AutomaticSize="Y",
BackgroundTransparency=1,
Text=ag.Title,
TextXAlignment="Left",
FontFace=Font.new(ab.Font,Enum.FontWeight.SemiBold),
ThemeTag={
TextColor3="PopupTitle",
},
TextSize=20,
TextWrapped=true,
Size=UDim2.new(1,al and-ag.IconSize-14 or 0,0,0)
})

local an=ac("Frame",{
BackgroundTransparency=1,
AutomaticSize="XY",
},{
ac("UIListLayout",{
Padding=UDim.new(0,14),
FillDirection="Horizontal",
VerticalAlignment="Center"
}),
al,am
})

local ao=ac("Frame",{
AutomaticSize="Y",
Size=UDim2.new(1,0,0,0),
BackgroundTransparency=1,
},{

an,
})

local ap
if ag.Content and ag.Content~=""then
ap=ac("TextLabel",{
Size=UDim2.new(1,0,0,0),
AutomaticSize="Y",
FontFace=Font.new(ab.Font,Enum.FontWeight.Medium),
TextXAlignment="Left",
Text=ag.Content,
TextSize=18,
TextTransparency=.2,
ThemeTag={
TextColor3="PopupContent",
},
BackgroundTransparency=1,
RichText=true,
TextWrapped=true,
})
end

local aq=ac("Frame",{
Size=UDim2.new(1,0,0,42),
BackgroundTransparency=1,
},{
ac("UIListLayout",{
Padding=UDim.new(0,9),
FillDirection="Horizontal",
HorizontalAlignment="Right"
})
})

local ar
if ag.Thumbnail and ag.Thumbnail.Image then
local as
if ag.Thumbnail.Title then
as=ac("TextLabel",{
Text=ag.Thumbnail.Title,
ThemeTag={
TextColor3="Text",
},
TextSize=18,
FontFace=Font.new(ab.Font,Enum.FontWeight.Medium),
BackgroundTransparency=1,
AutomaticSize="XY",
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
})
end
ar=ac("ImageLabel",{
Image=ag.Thumbnail.Image,
BackgroundTransparency=1,
Size=UDim2.new(0,aj,1,0),
Parent=ai.UIElements.Main,
ScaleType="Crop"
},{
as,
ac("UICorner",{
CornerRadius=UDim.new(0,0),
})
})
end

ac("Frame",{

Size=UDim2.new(1,ar and-aj or 0,1,0),
Position=UDim2.new(0,ar and aj or 0,0,0),
BackgroundTransparency=1,
Parent=ai.UIElements.Main
},{
ac("Frame",{

Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
},{
ac("UIListLayout",{
Padding=UDim.new(0,18),
FillDirection="Vertical",
}),
ao,
ap,
aq,
ac("UIPadding",{
PaddingTop=UDim.new(0,16),
PaddingLeft=UDim.new(0,16),
PaddingRight=UDim.new(0,16),
PaddingBottom=UDim.new(0,16),
})
}),
})

local as=a.load'm'.New

for at,au in next,ag.Buttons do
as(au.Title,au.Icon,au.Callback,au.Variant,aq,ai)
end

ai:Open()

return ag
end

return aa end function a.v()
return function(aa,ab)
return{
Dark={
Name="Dark",

Accent=Color3.fromHex"#18181b",
Dialog=Color3.fromHex"#1a1a1a",
Outline=Color3.fromHex"#FFFFFF",
Text=Color3.fromHex"#FFFFFF",
Placeholder=Color3.fromHex"#a1a1a1",
Background=Color3.fromHex"#101010",
Button=Color3.fromHex"#52525b",
Icon=Color3.fromHex"#a1a1aa",
Toggle=Color3.fromHex"#33C759",
Slider=Color3.fromHex"#0091FF",
Checkbox=Color3.fromHex"#0091FF",

PanelBackground=Color3.fromHex"#FFFFFF",
PanelBackgroundTransparency=0.95,

SliderIcon=Color3.fromHex"#908F95",
Primary=Color3.fromHex"#0091FF",

LabelBackground=Color3.fromHex"#000000",
LabelBackgroundTransparency=0.83,

ElementBackground=Color3.fromHex"#2A2A2C",
ElementBackgroundTransparency=0,
},

Light={
Name="Light",

Accent=Color3.fromHex"#efefef",
Dialog=Color3.fromHex"#f4f4f5",
Outline=Color3.fromHex"#ffffff",
Text=Color3.fromHex"#000000",
Placeholder=Color3.fromHex"#555555",
Background=Color3.fromHex"#FFFFFF",
Button=Color3.fromHex"#18181b",
Icon=Color3.fromHex"#52525b",
Toggle=Color3.fromHex"#33C759",
Slider=Color3.fromHex"#0091FF",
Checkbox=Color3.fromHex"#0091FF",

DropdownTabBackground=Color3.fromHex"#bebebe",
DropdownBackground=Color3.fromHex"#ffffff",

TabBackground=Color3.fromHex"#ffffff",
TabBackgroundHover=Color3.fromHex"#f3f3f3",
TabBackgroundHoverTransparency=0,
TabBackgroundActive=Color3.fromHex"#efefef",
TabBackgroundActiveTransparency=0,

PanelBackground=Color3.fromHex"#efefef",
PanelBackgroundTransparency=0,

LabelBackground=Color3.fromHex"#efefef",
LabelBackgroundTransparency=0,

ElementBackground=Color3.fromHex"#ffffff",
ElementBackgroundTransparency=0,
},

Rose={
Name="Rose",

Accent=Color3.fromHex"#be185d",
Dialog=Color3.fromHex"#4c0519",

Text=Color3.fromHex"#fdf2f8",
Placeholder=Color3.fromHex"#d67aa6",
Background=Color3.fromHex"#1f0308",
Button=Color3.fromHex"#e95f74",
Icon=Color3.fromHex"#fb7185",

ElementBackground=Color3.fromHex"#381E23",
ElementBackgroundTransparency=0,
},

Plant={
Name="Plant",

Accent=Color3.fromHex"#166534",
Dialog=Color3.fromHex"#052e16",

Text=Color3.fromHex"#f0fdf4",
Placeholder=Color3.fromHex"#4fbf7a",
Background=Color3.fromHex"#0a1b0f",
Button=Color3.fromHex"#16a34a",
Icon=Color3.fromHex"#4ade80",

ElementBackground=Color3.fromHex"#28342A",
ElementBackgroundTransparency=0,
},

Red={
Name="Red",

Accent=Color3.fromHex"#991b1b",
Dialog=Color3.fromHex"#450a0a",

Text=Color3.fromHex"#fef2f2",
Placeholder=Color3.fromHex"#d95353",
Background=Color3.fromHex"#1c0606",
Button=Color3.fromHex"#dc2626",
Icon=Color3.fromHex"#ef4444",

ElementBackground=Color3.fromHex"#322221",
ElementBackgroundTransparency=0,
},

Indigo={
Name="Indigo",

Accent=Color3.fromHex"#3730a3",
Dialog=Color3.fromHex"#1e1b4b",

Text=Color3.fromHex"#f1f5f9",
Placeholder=Color3.fromHex"#7078d9",
Background=Color3.fromHex"#0f0a2e",
Button=Color3.fromHex"#4f46e5",
Icon=Color3.fromHex"#6366f1",

ElementBackground=Color3.fromHex"#282543",
ElementBackgroundTransparency=0,
},

Sky={
Name="Sky",

Accent=Color3.fromHex"#00d4ff",
Dialog=Color3.fromHex"#0a4d66",

Text=Color3.fromHex"#e6f7ff",
Placeholder=Color3.fromHex"#66b3cc",
Background=Color3.fromHex"#051a26",
Button=Color3.fromHex"#00a8cc",
Icon=Color3.fromHex"#2db8d9",

Toggle=Color3.fromHex"#00d9d9",
Slider=Color3.fromHex"#00d4ff",
Checkbox=Color3.fromHex"#00d4ff",

PanelBackground=Color3.fromHex"#0d3a47",
PanelBackgroundTransparency=0.8,

ElementBackground=Color3.fromHex"#172E3B",
ElementBackgroundTransparency=0,
},

Violet={
Name="Violet",

Accent=Color3.fromHex"#6d28d9",
Dialog=Color3.fromHex"#3c1361",

Text=Color3.fromHex"#faf5ff",
Placeholder=Color3.fromHex"#8f7ee0",
Background=Color3.fromHex"#1e0a3e",
Button=Color3.fromHex"#7c3aed",
Icon=Color3.fromHex"#8b5cf6",

ElementBackground=Color3.fromHex"#342650",
ElementBackgroundTransparency=0,
},

Amber={
Name="Amber",

Accent=aa:Gradient({
["0"]={Color=Color3.fromHex"#b45309",Transparency=0},
["100"]={Color=Color3.fromHex"#d97706",Transparency=0},
},{Rotation=45}),

Dialog=aa:Gradient({
["0"]={Color=Color3.fromHex"#451a03",Transparency=0},
["100"]={Color=Color3.fromHex"#6b2e05",Transparency=0},
},{Rotation=90}),

Text=aa:Gradient({
["0"]={Color=Color3.fromHex"#fffbeb",Transparency=0},
["100"]={Color=Color3.fromHex"#fff7ed",Transparency=0},
},{Rotation=45}),

Placeholder=aa:Gradient({
["0"]={Color=Color3.fromHex"#d1a326",Transparency=0},
["100"]={Color=Color3.fromHex"#fbbf24",Transparency=0},
},{Rotation=45}),

Background=aa:Gradient({
["0"]={Color=Color3.fromHex"#1c1003",Transparency=0},
["100"]={Color=Color3.fromHex"#3f210d",Transparency=0},
},{Rotation=90}),

Button=aa:Gradient({
["0"]={Color=Color3.fromHex"#d97706",Transparency=0},
["100"]={Color=Color3.fromHex"#f59e0b",Transparency=0},
},{Rotation=45}),

Icon=Color3.fromHex"#f59e0b",

Toggle=aa:Gradient({
["0"]={Color=Color3.fromHex"#d97706",Transparency=0},
["100"]={Color=Color3.fromHex"#f59e0b",Transparency=0},
},{Rotation=45}),

Slider=Color3.fromHex"#d97706",

Checkbox=aa:Gradient({
["0"]={Color=Color3.fromHex"#d97706",Transparency=0},
["100"]={Color=Color3.fromHex"#fbbf24",Transparency=0},
},{Rotation=45}),

PanelBackground=Color3.fromHex"#FFFFFF",
PanelBackgroundTransparency=0.95,

ElementBackground=Color3.fromHex"#3A2E22",
ElementBackgroundTransparency=0,
},

Emerald={
Name="Emerald",

Accent=Color3.fromHex"#047857",
Dialog=Color3.fromHex"#022c22",

Text=Color3.fromHex"#ecfdf5",
Placeholder=Color3.fromHex"#3fbf8f",
Background=Color3.fromHex"#011411",
Button=Color3.fromHex"#059669",
Icon=Color3.fromHex"#10b981",

ElementBackground=Color3.fromHex"#202E2A",
ElementBackgroundTransparency=0,
},

Midnight={
Name="Midnight",

Accent=Color3.fromHex"#1e3a8a",
Dialog=Color3.fromHex"#0c1e42",

Text=Color3.fromHex"#dbeafe",
Placeholder=Color3.fromHex"#2f74d1",
Background=Color3.fromHex"#0a0f1e",
Button=Color3.fromHex"#2563eb",
Primary=Color3.fromHex"#2563eb",
Icon=Color3.fromHex"#5591f4",

ElementBackground=Color3.fromHex"#242836",
ElementBackgroundTransparency=0,
},

Crimson={
Name="Crimson",

Accent=Color3.fromHex"#b91c1c",
Dialog=Color3.fromHex"#450a0a",

Text=Color3.fromHex"#fef2f2",
Placeholder=Color3.fromHex"#6f757b",
Background=Color3.fromHex"#0c0404",
Button=Color3.fromHex"#991b1b",
Icon=Color3.fromHex"#dc2626",

ElementBackground=Color3.fromHex"#251F1F",
ElementBackgroundTransparency=0,
},

MonokaiPro={
Name="Monokai Pro",

Accent=Color3.fromHex"#fc9867",
Dialog=Color3.fromHex"#1e1e1e",

Text=Color3.fromHex"#fcfcfa",
Placeholder=Color3.fromHex"#afafaf",
Background=Color3.fromHex"#191622",
Button=Color3.fromHex"#ab9df2",
Icon=Color3.fromHex"#a9dc76",

ElementBackground=Color3.fromHex"#323039",
ElementBackgroundTransparency=0,

Metadata={
PullRequest=23,
},
},

CottonCandy={
Name="Cotton Candy",

Accent=Color3.fromHex"#ec4899",
Dialog=Color3.fromHex"#2d1b3d",

Text=Color3.fromHex"#fdf2f8",
Placeholder=Color3.fromHex"#8a5fd3",
Background=Color3.fromHex"#1a0b2e",
Button=Color3.fromHex"#d946ef",
Slider=Color3.fromHex"#d946ef",
Icon=Color3.fromHex"#06b6d4",

ElementBackground=Color3.fromHex"#312643",
ElementBackgroundTransparency=0,
},

Mellowsi={
Name="Mellowsi",

Accent=Color3.fromHex"#342A1E",
Dialog=Color3.fromHex"#291C13",

Text=Color3.fromHex"#F5EBDD",
Placeholder=Color3.fromHex"#9C8A73",
Background=Color3.fromHex"#1C1002",
Button=Color3.fromHex"#342A1E",
Icon=Color3.fromHex"#C9B79C",

Toggle=Color3.fromHex"#a9873f",
Slider=Color3.fromHex"#C9A24D",
Checkbox=Color3.fromHex"#C9A24D",

ElementBackground=Color3.fromHex"#33291E",
ElementBackgroundTransparency=0,

Metadata={
PullRequest=52,
},
},

Rainbow={
Name="Rainbow",

Accent=aa:Gradient({
["0"]={Color=Color3.fromHex"#00ff41",Transparency=0},
["33"]={Color=Color3.fromHex"#00ffff",Transparency=0},
["66"]={Color=Color3.fromHex"#0080ff",Transparency=0},
["100"]={Color=Color3.fromHex"#8000ff",Transparency=0},
},{Rotation=45}),

Dialog=aa:Gradient({
["0"]={Color=Color3.fromHex"#ff0080",Transparency=0},
["25"]={Color=Color3.fromHex"#8000ff",Transparency=0},
["50"]={Color=Color3.fromHex"#0080ff",Transparency=0},
["75"]={Color=Color3.fromHex"#00ff80",Transparency=0},
["100"]={Color=Color3.fromHex"#ff8000",Transparency=0},
},{Rotation=135}),

Text=Color3.fromHex"#ffffff",
Placeholder=Color3.fromHex"#00ff80",

Background=aa:Gradient({
["0"]={Color=Color3.fromHex"#ff0040",Transparency=0},
["20"]={Color=Color3.fromHex"#ff4000",Transparency=0},
["40"]={Color=Color3.fromHex"#ffff00",Transparency=0},
["60"]={Color=Color3.fromHex"#00ff40",Transparency=0},
["80"]={Color=Color3.fromHex"#0040ff",Transparency=0},
["100"]={Color=Color3.fromHex"#4000ff",Transparency=0},
},{Rotation=90}),

Button=aa:Gradient({
["0"]={Color=Color3.fromHex"#ff0080",Transparency=0},
["25"]={Color=Color3.fromHex"#ff8000",Transparency=0},
["50"]={Color=Color3.fromHex"#ffff00",Transparency=0},
["75"]={Color=Color3.fromHex"#80ff00",Transparency=0},
["100"]={Color=Color3.fromHex"#00ffff",Transparency=0},
},{Rotation=60}),

Icon=Color3.fromHex"#ffffff",
},
}
end end function a.w()

local aa={}

local ab=a.load'd'
local ac=ab.New local ad=
ab.Tween

function aa.New(ae,af,ag,ah,ai,aj)
local ak=ai or 10
local al
if af and af~=""then
al=ac("ImageLabel",{
Image=ab.Icon(af)[1],
ImageRectSize=ab.Icon(af)[2].ImageRectSize,
ImageRectOffset=ab.Icon(af)[2].ImageRectPosition,
Size=UDim2.new(0,21,0,21),
BackgroundTransparency=1,
ThemeTag={
ImageColor3="Icon",
},
})
end

local am=ac("TextLabel",{
BackgroundTransparency=1,
TextSize=17,
FontFace=Font.new(ab.Font,Enum.FontWeight.Regular),
Size=UDim2.new(1,al and-29 or 0,1,0),
TextXAlignment="Left",
ThemeTag={
TextColor3=ah and"Placeholder"or"Text",
},
Text=ae,
})

local an=ac("TextButton",{
Size=UDim2.new(1,0,0,42),
Parent=ag,
BackgroundTransparency=1,
Text="",
},{
ac("Frame",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
},{
ab.NewRoundFrame(ak,"Squircle",{
ThemeTag={
ImageColor3="Placeholder",
},
Size=UDim2.new(1,0,1,0),
ImageTransparency=0.85,
}),
not aj and ab.NewRoundFrame(ak,"SquircleGlass",{
ThemeTag={
ImageColor3="Outline",
},
Size=UDim2.new(1,1,1,1),
ImageTransparency=0.9,
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
})or nil,
ab.NewRoundFrame(ak,"Squircle",{
Size=UDim2.new(1,0,1,0),
Name="Frame",
ThemeTag={
ImageColor3="LabelBackground",
ImageTransparency="LabelBackgroundTransparency",
},

},{
ac("UIPadding",{
PaddingLeft=UDim.new(0,12),
PaddingRight=UDim.new(0,12),
}),
ac("UIListLayout",{
FillDirection="Horizontal",
Padding=UDim.new(0,8),
VerticalAlignment="Center",
HorizontalAlignment="Left",
}),
al,
am,
}),
}),
})

return an
end

return aa end function a.x()

local aa={}

local ab=cloneref or clonereference or function(ab)
return ab
end
local ac=ab(game:GetService"UserInputService")

local ad=a.load'd'
local ae=ad.New

function aa.New(af,ag,ah,ai,aj)
local ak=ae("Frame",{
Size=UDim2.new(0,ai,1,0),
BackgroundTransparency=1,
Position=UDim2.new(1,0,0,0),
AnchorPoint=Vector2.new(1,0),
Parent=ag,
ZIndex=999,
Active=true,
})

local al=ad.NewRoundFrame(ai/2,"Squircle",{
Size=UDim2.new(1,0,0,0),
ImageTransparency=0.85,
ThemeTag={ImageColor3="Text"},
Parent=ak,
})

local am=ae("Frame",{
Size=UDim2.new(1,12,1,12),
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
BackgroundTransparency=1,
Active=true,
ZIndex=999,
Parent=al,
})

local an=ad:GenerateUniqueID()
local ao=false
local ap,aq

local function UpdateVisuals()
local ar=af.AbsoluteCanvasSize.Y
local as=af.AbsoluteWindowSize.Y

if ar<=as then
al.Visible=false
return
end

al.Visible=true

local at=math.clamp(as/ar,0.05,1)
al.Size=UDim2.new(1,0,at,0)

local au=ar-as
local av=1-at

if au>0 then
local aw=af.CanvasPosition.Y/au
al.Position=UDim2.new(0,0,math.clamp(aw*av,0,av),0)
else
al.Position=UDim2.new(0,0,0,0)
end
end

local function StopDrag()
if aj.CurrentInput==an then
aj.CurrentInput=nil
end
ao=false
af.ScrollingEnabled=true
if ap then
ap:Disconnect()
end
if aq then
aq:Disconnect()
end
end

af.Destroying:Connect(function()
if ap then ap:Disconnect() end
if aq then aq:Disconnect() end
end)
ad.AddSignal(am.InputBegan,function(ar)
if
ar.UserInputType~=Enum.UserInputType.MouseButton1
and ar.UserInputType~=Enum.UserInputType.Touch
then
return
end
if ao then
return
end
if aj.CurrentInput and aj.CurrentInput~=an then
return
end

aj.CurrentInput=an

ao=true
af.ScrollingEnabled=false

local as=ar.Position.Y
local at=af.CanvasPosition.Y

ap=ac.InputChanged:Connect(function(au)
if
au.UserInputType==Enum.UserInputType.MouseMovement
or au.UserInputType==Enum.UserInputType.Touch
then
local av=au.Position.Y-as

local aw=af.AbsoluteCanvasSize.Y
local ax=af.AbsoluteWindowSize.Y
local ay=math.max(aw-ax,0)

local az=ak.AbsoluteSize.Y
local aA=al.AbsoluteSize.Y
local aB=math.max(az-aA,1)

local b=av*(ay/aB)

af.CanvasPosition=
Vector2.new(af.CanvasPosition.X,math.clamp(at+b,0,ay))
end
end)

aq=ac.InputEnded:Connect(function(au)
if au.UserInputType==ar.UserInputType then
if aj.CurrentInput and aj.CurrentInput~=an then
return
end

aj.CurrentInput=nil

StopDrag()
end
end)
end)

ad.AddSignal(af:GetPropertyChangedSignal"AbsoluteWindowSize",UpdateVisuals)
ad.AddSignal(af:GetPropertyChangedSignal"AbsoluteCanvasSize",UpdateVisuals)
ad.AddSignal(af:GetPropertyChangedSignal"CanvasPosition",UpdateVisuals)

UpdateVisuals()

return ak
end

return aa end function a.y()

local aa={}

local ab=a.load'd'
local ac=ab.New
local ad=ab.Tween

function aa.New(ae,af,ag)
local ah={
Title=af.Title or"Tag",
Icon=af.Icon,
Color=af.Color or Color3.fromHex"#315dff",
Radius=af.Radius or 999,
Border=af.Border or false,

TagFrame=nil,
Height=26,
Padding=10,
TextSize=14,
IconSize=16,
}

local ai
if ah.Icon then
ai=ab.Image(ah.Icon,ah.Icon,0,af.Window,"Tag",false)

ai.Size=UDim2.new(0,ah.IconSize,0,ah.IconSize)
ai.ImageLabel.ImageColor3=typeof(ah.Color)=="Color3"
and ab.GetTextColorForHSB(ah.Color)
or typeof(ah.Color)=="string"
and(ab.GetTextColorForHSB(ab.GetThemeProperty(ah.Color,ab.Theme)))
end

local aj=ac("TextLabel",{
BackgroundTransparency=1,
AutomaticSize="XY",
TextSize=ah.TextSize,
FontFace=Font.new(ab.Font,Enum.FontWeight.SemiBold),
Text=ah.Title,
TextColor3=typeof(ah.Color)=="Color3"and ab.GetTextColorForHSB(ah.Color)or typeof(
ah.Color
)=="string"and(ab.GetTextColorForHSB(ab.GetThemeProperty(ah.Color,ab.Theme))),
})

local ak

if typeof(ah.Color)=="table"then
ak=ac"UIGradient"
for al,am in next,ah.Color do
ak[al]=am
end

aj.TextColor3=ab.GetTextColorForHSB(ab.GetAverageColor(ak))
if ai then
ai.ImageLabel.ImageColor3=ab.GetTextColorForHSB(ab.GetAverageColor(ak))
end
end

local al=ab.NewRoundFrame(ah.Radius,"Squircle",{
AutomaticSize="X",
Size=UDim2.new(0,0,0,ah.Height),
Parent=ag,
ImageColor3=typeof(ah.Color)=="Color3"and ah.Color
or typeof(ah.Color)=="table"and Color3.new(1,1,1)
or nil,
ThemeTag=typeof(ah.Color)=="string"and{
ImageColor3=ah.Color,
},
},{
ak,
ab.NewRoundFrame(ah.Radius+1,"SquircleGlass",{
Size=UDim2.new(1,1,1,1),
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
ThemeTag={
ImageColor3="White",
},
ImageTransparency=0.75,
}),
ac("Frame",{
Size=UDim2.new(0,0,1,0),
AutomaticSize="X",
Name="Content",
BackgroundTransparency=1,
},{
ai,
aj,
ac("UIPadding",{
PaddingLeft=UDim.new(0,ah.Padding),
PaddingRight=UDim.new(0,ah.Padding),
}),
ac("UIListLayout",{
FillDirection="Horizontal",
VerticalAlignment="Center",
Padding=UDim.new(0,ah.Padding/1.5),
}),
}),
})

function ah.SetTitle(am,an)
ah.Title=an
aj.Text=an

return ah
end

function ah.SetColor(am,an)
ah.Color=an
if typeof(an)=="table"then
local ao=ab.GetAverageColor(an)
ad(aj,0.06,{TextColor3=ab.GetTextColorForHSB(ao)}):Play()
local ap=al:FindFirstChildOfClass"UIGradient"or ac("UIGradient",{Parent=al})
for aq,ar in next,an do
ap[aq]=ar
end
ad(al,0.06,{ImageColor3=Color3.new(1,1,1)}):Play()
else
if ak then
ak:Destroy()
end
ad(aj,0.06,{TextColor3=ab.GetTextColorForHSB(an)}):Play()
if ai then
ad(ai.ImageLabel,0.06,{ImageColor3=ab.GetTextColorForHSB(an)}):Play()
end
ad(al,0.06,{ImageColor3=an}):Play()
end

return ah
end

function ah.SetIcon(am,an)
ah.Icon=an

if an then
ai=ab.Image(an,an,0,af.Window,"Tag",false)

ai.Size=UDim2.new(0,ah.IconSize,0,ah.IconSize)
ai.Parent=al

if typeof(ah.Color)=="Color3"then
ai.ImageLabel.ImageColor3=ab.GetTextColorForHSB(ah.Color)
elseif typeof(ah.Color)=="table"then
ai.ImageLabel.ImageColor3=ab.GetTextColorForHSB(ab.GetAverageColor(ak))
end
else
if ai then
ai:Destroy()
ai=nil
end
end
return ah
end

function ah.Destroy(am)
al:Destroy()
return ah
end

ab:OnThemeChange(function(am,an)
aj.TextColor3=ab.GetTextColorForHSB(ab.GetThemeProperty(ah.Color,ab.Theme))
ai.ImageLabel.ImageColor3=
ab.GetTextColorForHSB(ab.GetThemeProperty(ah.Color,ab.Theme))
end)

return ah
end

return aa end function a.A()
local aa={}

local ab=a.load'd'
local ac=ab.New
local ad=ab.Tween

local ae=(cloneref or clonereference or function(ae)return ae end)

ae(game:GetService"UserInputService")

function aa.New(af)
local ag={
Button=nil
}

local ah

local ai=ac("TextLabel",{
Text=af.Title,
TextSize=17,
FontFace=Font.new(ab.Font,Enum.FontWeight.Medium),
BackgroundTransparency=1,
AutomaticSize="XY",
})

local aj=ac("Frame",{
Size=UDim2.new(0,36,0,36),
BackgroundTransparency=1,
Name="Drag",
},{
ac("ImageLabel",{
Image=ab.Icon"move"[1],
ImageRectOffset=ab.Icon"move"[2].ImageRectPosition,
ImageRectSize=ab.Icon"move"[2].ImageRectSize,
Size=UDim2.new(0,18,0,18),
BackgroundTransparency=1,
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
ThemeTag={
ImageColor3="Icon",
},
ImageTransparency=.3,
})
})
local ak=ac("Frame",{
Size=UDim2.new(0,1,1,0),
Position=UDim2.new(0,36,0.5,0),
AnchorPoint=Vector2.new(0,0.5),
BackgroundColor3=Color3.new(1,1,1),
BackgroundTransparency=.9,
})

local al=ac("Frame",{
Size=UDim2.new(0,0,0,0),
Position=UDim2.new(0.5,0,0,28),
AnchorPoint=Vector2.new(0.5,0.5),
Parent=af.Parent,
BackgroundTransparency=1,
Active=true,
Visible=false,
})

local am=ac("UIScale",{
Scale=1,
})

local an=ac("Frame",{
Size=UDim2.new(0,0,0,44),
AutomaticSize="X",
Parent=al,
Active=false,
BackgroundTransparency=.25,
ZIndex=99,
BackgroundColor3=Color3.new(0,0,0),
},{
am,
ac("UICorner",{
CornerRadius=UDim.new(1,0)
}),
ac("UIStroke",{
Thickness=1,
ApplyStrokeMode="Border",
Color=Color3.new(1,1,1),
Transparency=0,
},{
ac("UIGradient",{
Color=ColorSequence.new(Color3.fromHex"40c9ff",Color3.fromHex"e81cff")
})
}),
aj,
ak,

ac("UIListLayout",{
Padding=UDim.new(0,4),
FillDirection="Horizontal",
VerticalAlignment="Center",
}),

ac("TextButton",{
AutomaticSize="XY",
Active=true,
BackgroundTransparency=1,
Size=UDim2.new(0,0,0,36),

BackgroundColor3=Color3.new(1,1,1),
},{
ac("UICorner",{
CornerRadius=UDim.new(1,-4)
}),
ah,
ac("UIListLayout",{
Padding=UDim.new(0,af.UIPadding),
FillDirection="Horizontal",
VerticalAlignment="Center",
}),
ai,
ac("UIPadding",{
PaddingLeft=UDim.new(0,11),
PaddingRight=UDim.new(0,11),
}),
}),
ac("UIPadding",{
PaddingLeft=UDim.new(0,4),
PaddingRight=UDim.new(0,4),
})
})

ag.Button=an

function ag.SetIcon(ao,ap)
if ah then
ah:Destroy()
end
if ap then
ah=ab.Image(
ap,
af.Title,
0,
af.Folder,
"OpenButton",
true,
af.IconThemed
)
ah.Size=UDim2.new(0,22,0,22)
ah.LayoutOrder=-1
ah.Parent=ag.Button.TextButton
end
end

if af.Icon then
ag:SetIcon(af.Icon)
end

ab.AddSignal(an:GetPropertyChangedSignal"AbsoluteSize",function()
al.Size=UDim2.new(
0,an.AbsoluteSize.X,
0,an.AbsoluteSize.Y
)
end)

ab.AddSignal(an.TextButton.MouseEnter,function()
ad(an.TextButton,.1,{BackgroundTransparency=.93}):Play()
end)
ab.AddSignal(an.TextButton.MouseLeave,function()
ad(an.TextButton,.1,{BackgroundTransparency=1}):Play()
end)

local ao=ab.Drag(al)

function ag.Visible(ap,aq)
al.Visible=aq
end

function ag.SetScale(ap,aq)
am.Scale=aq
end

function ag.Edit(ap,aq)
local ar={
Title=aq.Title,
Icon=aq.Icon,
Enabled=aq.Enabled,
Position=aq.Position,
OnlyIcon=aq.OnlyIcon or false,
Draggable=aq.Draggable or nil,
OnlyMobile=aq.OnlyMobile,
CornerRadius=aq.CornerRadius or UDim.new(1,0),
StrokeThickness=aq.StrokeThickness or 2,
Scale=aq.Scale or 1,
Color=aq.Color
or ColorSequence.new(Color3.fromHex"40c9ff",Color3.fromHex"e81cff"),
}

if ar.Enabled==false then
af.IsOpenButtonEnabled=false
end

if ar.OnlyMobile~=false then
ar.OnlyMobile=true
else
af.IsPC=false
end

if ar.Draggable==false and aj and ak then
aj.Visible=ar.Draggable
ak.Visible=ar.Draggable

if ao then
ao:Set(ar.Draggable)
end
end

if ar.Position and al then
al.Position=ar.Position
end

if ar.OnlyIcon==true and ai then
ai.Visible=false
an.TextButton.UIPadding.PaddingLeft=UDim.new(0,7)
an.TextButton.UIPadding.PaddingRight=UDim.new(0,7)
elseif ar.OnlyIcon==false then
ai.Visible=true
an.TextButton.UIPadding.PaddingLeft=UDim.new(0,11)
an.TextButton.UIPadding.PaddingRight=UDim.new(0,11)
end

if ai then
if ar.Title then
ai.Text=ar.Title
ab:ChangeTranslationKey(ai,ar.Title)
elseif ar.Title==nil then

end
end

if ar.Icon then
ag:SetIcon(ar.Icon)
end

an.UIStroke.UIGradient.Color=ar.Color
if Glow then
Glow.UIGradient.Color=ar.Color
end

an.UICorner.CornerRadius=ar.CornerRadius
an.TextButton.UICorner.CornerRadius=UDim.new(ar.CornerRadius.Scale,ar.CornerRadius.Offset-4)
an.UIStroke.Thickness=ar.StrokeThickness

ag:SetScale(ar.Scale)
end

return ag
end

return aa end function a.B()
local aa={}

local ab=a.load'd'
local ac=ab.New
local ad=ab.Tween

function aa.New(ae,af,ag,ah,ai,aj)
local ak={
Container=nil,
TooltipSize=16,

TooltipArrowSizeX=ai=="Small"and 16 or 24,
TooltipArrowSizeY=ai=="Small"and 6 or 9,

PaddingX=ai=="Small"and 12 or 14,
PaddingY=ai=="Small"and 7 or 9,

Radius=999,

TitleFrame=nil,
}

ah=ah or""
aj=aj~=false

local al=ac("TextLabel",{
AutomaticSize="XY",
TextWrapped=aj,
BackgroundTransparency=1,
FontFace=Font.new(ab.Font,Enum.FontWeight.Medium),
Text=ae,
TextSize=ai=="Small"and 15 or 17,
TextTransparency=1,
ThemeTag={
TextColor3="Tooltip"..ah.."Text",
}
})

ak.TitleFrame=al

local am=ac("UIScale",{
Scale=.9
})

local an=ac("Frame",{
AnchorPoint=Vector2.new(0.5,0),
AutomaticSize="XY",
BackgroundTransparency=1,
Parent=af,

Visible=false
},{
ac("UISizeConstraint",{
MaxSize=Vector2.new(400,math.huge)
}),
ac("Frame",{
AutomaticSize="XY",
BackgroundTransparency=1,
LayoutOrder=99,
Visible=ag,
Name="Arrow",
},{
ac("ImageLabel",{
Size=UDim2.new(0,ak.TooltipArrowSizeX,0,ak.TooltipArrowSizeY),
BackgroundTransparency=1,

Image="rbxassetid://105854070513330",
ThemeTag={
ImageColor3="Tooltip"..ah,
},
},{

}),
}),
ab.NewRoundFrame(ak.Radius,"Squircle",{
AutomaticSize="XY",
ThemeTag={
ImageColor3="Tooltip"..ah,
},
ImageTransparency=1,
Name="Background",
},{

ac("Frame",{

AutomaticSize="XY",
BackgroundTransparency=1,
},{
ac("UICorner",{
CornerRadius=UDim.new(0,16),
}),
ac("UIListLayout",{
Padding=UDim.new(0,12),
FillDirection="Horizontal",
VerticalAlignment="Center"
}),

al,
ac("UIPadding",{
PaddingTop=UDim.new(0,ak.PaddingY),
PaddingLeft=UDim.new(0,ak.PaddingX),
PaddingRight=UDim.new(0,ak.PaddingX),
PaddingBottom=UDim.new(0,ak.PaddingY),
}),
})
}),
am,
ac("UIListLayout",{
Padding=UDim.new(0,0),
FillDirection="Vertical",
VerticalAlignment="Center",
HorizontalAlignment="Center",
}),
})
ak.Container=an

function ak.Open(ao)
an.Visible=true

ad(an.Background,.2,{ImageTransparency=0},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
ad(an.Arrow.ImageLabel,.2,{ImageTransparency=0},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
ad(al,.2,{TextTransparency=0},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
ad(am,.22,{Scale=1},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end

function ak.Close(ao,ap)

ad(an.Background,.3,{ImageTransparency=1},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
ad(an.Arrow.ImageLabel,.2,{ImageTransparency=1},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
ad(al,.3,{TextTransparency=1},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
ad(am,.35,{Scale=.9},Enum.EasingStyle.Quint,Enum.EasingDirection.In):Play()

ap=ap~=false
if ap then
task.wait(.35)

an.Visible=false
an:Destroy()
end
end

return ak
end

return aa end function a.C()
game:GetService"ReplicatedStorage"
local aa=a.load'd'
local ab=aa.New
local ac=aa.NewRoundFrame
local ad=aa.Tween

local ae=(cloneref or clonereference or function(ae)
return ae
end)

ae(game:GetService"UserInputService")

local af=a.load'y'

local function Color3ToHSB(ag)
local ah,ai,aj=ag.R,ag.G,ag.B
local ak=math.max(ah,ai,aj)
local al=math.min(ah,ai,aj)
local am=ak-al

local an=0
if am~=0 then
if ak==ah then
an=(ai-aj)/am%6
elseif ak==ai then
an=(aj-ah)/am+2
else
an=(ah-ai)/am+4
end
an=an*60
else
an=0
end

local ao=(ak==0)and 0 or(am/ak)
local ap=ak

return{
h=math.floor(an+0.5),
s=ao,
b=ap,
}
end

local function GetPerceivedBrightness(ag)
local ah=ag.R
local ai=ag.G
local aj=ag.B
return 0.299*ah+0.587*ai+0.114*aj
end

local function GetTextColorForHSB(ag)
local ah=Color3ToHSB(ag)local
ai, aj, ak=ah.h, ah.s, ah.b
if GetPerceivedBrightness(ag)>0.5 then
return Color3.fromHSV(ai/360,0,0.05)
else
return Color3.fromHSV(ai/360,0,0.98)
end
end

return function(ag)
local ah={
Title=ag.Title,
Desc=ag.Desc or nil,
Hover=ag.Hover,
Thumbnail=ag.Thumbnail,
ThumbnailSize=ag.ThumbnailSize or 80,
Image=ag.Image,
IconThemed=ag.IconThemed or false,
ImageSize=ag.ImageSize or 30,
Color=ag.Color,
Scalable=ag.Scalable,
Parent=ag.Parent,
Justify=ag.Justify or"Between",
UIPadding=ag.Window.ElementConfig.UIPadding,
UICorner=ag.Window.ElementConfig.UICorner,
Size=ag.Size or"Default",
Tags=ag.Tags or{},
UIElements={},

Index=ag.Index,
}

local ai=ah.Size=="Small"and-4 or ah.Size=="Large"and 4 or 0
local aj=ah.Size=="Small"and-4 or ah.Size=="Large"and 4 or 0

local ak=ah.ImageSize
local al=ah.ThumbnailSize
local am=true

local an=0

local ao
local ap
if ah.Thumbnail then
ao=aa.Image(
ah.Thumbnail,
ah.Title,
ag.Window.NewElements and ah.UICorner-11 or(ah.UICorner-4),
ag.Window.Folder,
"Thumbnail",
false,
ah.IconThemed
)
ao.Size=UDim2.new(1,0,0,al)
end
if ah.Image then
ap=aa.Image(
ah.Image,
ah.Title,
ag.Window.NewElements and ah.UICorner-11 or(ah.UICorner-4),
ag.Window.Folder,
"Image",
ah.IconThemed,
not ah.Color and true or false,
"ElementIcon"
)

if typeof(ah.Color)=="string"and not string.find(ah.Image,"rbxthumb")then
ap.ImageLabel.ImageColor3=GetTextColorForHSB(Color3.fromHex(aa.Colors[ah.Color]))
elseif typeof(ah.Color)=="Color3"and not string.find(ah.Image,"rbxthumb")then
ap.ImageLabel.ImageColor3=GetTextColorForHSB(ah.Color)
end

ap.Size=UDim2.new(0,ak,0,ak)

an=ak
end

local function CreateText(aq,ar)
local as=typeof(ah.Color)=="string"
and GetTextColorForHSB(Color3.fromHex(aa.Colors[ah.Color]))
or typeof(ah.Color)=="Color3"and GetTextColorForHSB(ah.Color)

return ab("TextLabel",{
BackgroundTransparency=1,
Text=aq or"",
TextSize=ar=="Desc"and 15 or 17,
TextXAlignment="Left",
ThemeTag={
TextColor3=not ah.Color and("Element"..ar)or nil,
},
TextColor3=ah.Color and as or nil,
TextTransparency=ar=="Desc"and 0.3 or 0,
TextWrapped=true,
Size=UDim2.new(ah.Justify=="Between"and 1 or 0,0,0,0),
AutomaticSize=ah.Justify=="Between"and"Y"or"XY",
FontFace=Font.new(aa.Font,ar=="Desc"and Enum.FontWeight.Medium or Enum.FontWeight.SemiBold),
})
end

local aq=CreateText(ah.Title,"Title")
local ar=CreateText(ah.Desc,"Desc")
if not ah.Title or ah.Title==""then
ar.Visible=false
end
if not ah.Desc or ah.Desc==""then
ar.Visible=false
end

ah.UIElements.Title=aq
ah.UIElements.Desc=ar

ah.UIElements.Container=ab("Frame",{
Size=UDim2.new(1,0,1,0),
AutomaticSize="Y",
BackgroundTransparency=1,
},{
ab("UIListLayout",{
Padding=UDim.new(0,ah.UIPadding),
FillDirection="Vertical",
VerticalAlignment="Center",
HorizontalAlignment=ah.Justify=="Between"and"Left"or"Center",
}),
ao,
ab("Frame",{
Size=UDim2.new(
ah.Justify=="Between"and 1 or 0,
ah.Justify=="Between"and-ag.TextOffset or 0,
0,
0
),
AutomaticSize=ah.Justify=="Between"and"Y"or"XY",
BackgroundTransparency=1,
Name="TitleFrame",
},{
ab("UIListLayout",{
Padding=UDim.new(0,ah.UIPadding),
FillDirection="Horizontal",
VerticalAlignment=ag.Window.NewElements and(ah.Justify=="Between"and"Top"or"Center")
or"Center",
HorizontalAlignment=ah.Justify~="Between"and ah.Justify or"Center",
}),
ap,
ab("Frame",{
BackgroundTransparency=1,
AutomaticSize=ah.Justify=="Between"and"Y"or"XY",
Size=UDim2.new(
ah.Justify=="Between"and 1 or 0,
ah.Justify=="Between"and(ap and-an-ah.UIPadding or-an)
or 0,
1,
0
),
Name="TitleFrame",
},{
ab("UIPadding",{
PaddingTop=UDim.new(0,(ag.Window.NewElements and ah.UIPadding/2 or 0)+aj),
PaddingLeft=UDim.new(0,(ag.Window.NewElements and ah.UIPadding/2 or 0)+ai),
PaddingRight=UDim.new(
0,
(ag.Window.NewElements and ah.UIPadding/2 or 0)+ai
),
PaddingBottom=UDim.new(
0,
(ag.Window.NewElements and ah.UIPadding/2 or 0)+aj
),
}),
ab("UIListLayout",{
Padding=UDim.new(0,6),
FillDirection="Vertical",
VerticalAlignment="Center",
HorizontalAlignment="Left",
}),
ab("ScrollingFrame",{
Size=UDim2.new(1,0,0,0),
AutomaticSize="Y",
LayoutOrder=-99,
BackgroundTransparency=1,
ScrollingDirection="X",
CanvasSize=UDim2.new(0,0,0,0),
ScrollBarThickness=0,
Visible=false,
},{
ab("UIListLayout",{
FillDirection="Horizontal",
VerticalAlignment="Center",
HorizontalAlignment="Left",
Padding=UDim.new(0,ag.Window.UIPadding/2),
}),
}),
ab("Frame",{
Name="Space",
Size=UDim2.new(1,0,0,0),
BackgroundTransparency=1,
Visible=false,
}),
aq,
ar,
}),
}),
})

for as,at in next,ag.Tags or{}do
if not ah.UIElements.Container.TitleFrame.TitleFrame.ScrollingFrame.Visible then
ah.UIElements.Container.TitleFrame.TitleFrame.ScrollingFrame.Visible=true
ah.UIElements.Container.TitleFrame.TitleFrame.Space.Visible=true
end
af:New(at,ah.UIElements.Container.TitleFrame.TitleFrame.ScrollingFrame)
end

aa.AddSignal(
ah.UIElements.Container.TitleFrame.TitleFrame.ScrollingFrame.UIListLayout:GetPropertyChangedSignal
"AbsoluteContentSize"
,
function()
ah.UIElements.Container.TitleFrame.TitleFrame.ScrollingFrame.Size=UDim2.new(
1,
0,
0,
ah.UIElements.Container.TitleFrame.TitleFrame.ScrollingFrame.UIListLayout.AbsoluteContentSize.Y
/ag.ParentConfig.UIScale
)
end
)

local as=aa.Image("lock","lock",0,ag.Window.Folder,"Lock",false)
as.Size=UDim2.new(0,20,0,20)
as.ImageLabel.ImageColor3=Color3.new(1,1,1)
as.ImageLabel.ImageTransparency=0.4

local at=ab("TextLabel",{
Text="Locked",
TextSize=18,
FontFace=Font.new(aa.Font,Enum.FontWeight.Medium),
AutomaticSize="XY",
BackgroundTransparency=1,
TextColor3=Color3.new(1,1,1),
TextTransparency=0.05,
})

local au=ab("Frame",{
Size=UDim2.new(1,ah.UIPadding*2,1,ah.UIPadding*2),
BackgroundTransparency=1,
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
ZIndex=9999999,
})

local av,aw=ac(ah.UICorner,"Squircle",{
Size=UDim2.new(1,0,1,0),
ImageTransparency=0.25,
ImageColor3=Color3.new(0,0,0),
Visible=false,
Active=false,
Parent=au,
},{
ab("UIListLayout",{
FillDirection="Horizontal",
VerticalAlignment="Center",
HorizontalAlignment="Center",
Padding=UDim.new(0,8),
}),
as,
at,
},nil,true)local

ax=ac(ah.UICorner,"Squircle-Outline",{
Size=UDim2.new(1,0,1,0),
ImageTransparency=1,
Active=false,
ThemeTag={
ImageColor3="Text",
},
Parent=au,
},{
ab("UIListLayout",{
FillDirection="Horizontal",
VerticalAlignment="Center",
HorizontalAlignment="Center",
Padding=UDim.new(0,8),
}),
},nil,true)

local ay,az=ac(ah.UICorner,"Squircle",{
Size=UDim2.new(1,0,1,0),
ImageTransparency=1,
Active=false,
ThemeTag={
ImageColor3="Text",
},
Parent=au,
},{
ab("UIListLayout",{
FillDirection="Horizontal",
VerticalAlignment="Center",
HorizontalAlignment="Center",
Padding=UDim.new(0,8),
}),
},nil,true)local

aA=ac(ah.UICorner,"Squircle-Outline",{
Size=UDim2.new(1,0,1,0),
ImageTransparency=1,
Visible=false,
Active=false,
ThemeTag={
ImageColor3="Text",
},
Parent=au,
},{
ab("UIListLayout",{
FillDirection="Horizontal",
VerticalAlignment="Center",
HorizontalAlignment="Center",
Padding=UDim.new(0,8),
}),
ab("UIGradient",{
Name="HoverGradient",
Color=ColorSequence.new{
ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
ColorSequenceKeypoint.new(0.5,Color3.new(1,1,1)),
ColorSequenceKeypoint.new(1,Color3.new(1,1,1)),
},
Transparency=NumberSequence.new{
NumberSequenceKeypoint.new(0,1),
NumberSequenceKeypoint.new(0.25,0.9),
NumberSequenceKeypoint.new(0.5,0.3),
NumberSequenceKeypoint.new(0.75,0.9),
NumberSequenceKeypoint.new(1,1),
},
}),
},nil,true)

local aB,b=ac(ah.UICorner,"Squircle",{
Size=UDim2.new(1,0,1,0),
ImageTransparency=1,
Active=false,
ThemeTag={
ImageColor3="Text",
},
Parent=au,
},{
ab("UIGradient",{
Name="HoverGradient",
Color=ColorSequence.new{
ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
ColorSequenceKeypoint.new(0.5,Color3.new(1,1,1)),
ColorSequenceKeypoint.new(1,Color3.new(1,1,1)),
},
Transparency=NumberSequence.new{
NumberSequenceKeypoint.new(0,1),
NumberSequenceKeypoint.new(0.25,0.9),
NumberSequenceKeypoint.new(0.5,0.3),
NumberSequenceKeypoint.new(0.75,0.9),
NumberSequenceKeypoint.new(1,1),
},
}),
ab("UIListLayout",{
FillDirection="Horizontal",
VerticalAlignment="Center",
HorizontalAlignment="Center",
Padding=UDim.new(0,8),
}),
},nil,true)

local d,f=ac(ah.UICorner,"Squircle",{
Size=UDim2.new(1,0,0,0),
AutomaticSize="Y",
ImageTransparency=ah.Color and 0.05 or(not ag.Window.NewElements and 0.93 or nil),

Parent=ag.Parent,
ThemeTag={
ImageColor3=not ah.Color and(ag.Window.NewElements and"ElementBackground"or"Text")or nil,
ImageTransparency=not ah.Color
and(ag.Window.NewElements and"ElementBackgroundTransparency"or nil)
or nil,
},
ImageColor3=ah.Color and(typeof(ah.Color)=="string"and Color3.fromHex(
aa.Colors[ah.Color]
)or typeof(ah.Color)=="Color3"and ah.Color)or nil,
},{
ah.UIElements.Container,
au,
ab("UIPadding",{
PaddingTop=UDim.new(0,ah.UIPadding),
PaddingLeft=UDim.new(0,ah.UIPadding),
PaddingRight=UDim.new(0,ah.UIPadding),
PaddingBottom=UDim.new(0,ah.UIPadding),
}),
},true,true)

ah.UIElements.Main=d
ah.UIElements.Locked=av

if ah.Hover then
aa.AddSignal(d.MouseEnter,function()
if am then

ad(aB,0.12,{ImageTransparency=0.9}):Play()
ad(aA,0.12,{ImageTransparency=0.8}):Play()
aa.AddSignal(d.MouseMoved,function(g,h)
aB.HoverGradient.Offset=
Vector2.new(((g-d.AbsolutePosition.X)/d.AbsoluteSize.X)-0.5,0)
aA.HoverGradient.Offset=
Vector2.new(((g-d.AbsolutePosition.X)/d.AbsoluteSize.X)-0.5,0)
end)
end
end)
aa.AddSignal(d.InputEnded,function()
if am then

ad(aB,0.12,{ImageTransparency=1}):Play()
ad(aA,0.12,{ImageTransparency=1}):Play()
end
end)
end

function ah.SetTitle(g,h)
ah.Title=h
aq.Text=h
end

function ah.SetDesc(g,h)
ah.Desc=h
ar.Text=h or""
if not h then
ar.Visible=false
elseif not ar.Visible then
ar.Visible=true
end
end

function ah.Colorize(g,h,i)
if ah.Color then
h[i]=typeof(ah.Color)=="string"
and GetTextColorForHSB(Color3.fromHex(aa.Colors[ah.Color]))
or typeof(ah.Color)=="Color3"and GetTextColorForHSB(ah.Color)
or nil
end
end

if ag.ElementTable then
aa.AddSignal(aq:GetPropertyChangedSignal"Text",function()
if ah.Title~=aq.Text then
ah:SetTitle(aq.Text)
ag.ElementTable.Title=aq.Text
end
end)
aa.AddSignal(ar:GetPropertyChangedSignal"Text",function()
if ah.Desc~=ar.Text then
ah:SetDesc(ar.Text)
ag.ElementTable.Desc=ar.Text
end
end)
end

function ah.SetThumbnail(g,h,i)
ah.Thumbnail=h
if i then
ah.ThumbnailSize=i
al=i
end

if ao then
if h then
ao:Destroy()
ao=aa.Image(
h,
ah.Title,
ah.UICorner-3,
ag.Window.Folder,
"Thumbnail",
false,
ah.IconThemed
)
if ao then
ao.Size=UDim2.new(1,0,0,al)
ao.Parent=ah.UIElements.Container
local l=ah.UIElements.Container:FindFirstChild"UIListLayout"
if l then
ao.LayoutOrder=-1
end
end
else
ao.Visible=false
end
else
if h then
ao=aa.Image(
h,
ah.Title,
ah.UICorner-3,
ag.Window.Folder,
"Thumbnail",
false,
ah.IconThemed
)
if ao then
ao.Size=UDim2.new(1,0,0,al)
ao.Parent=ah.UIElements.Container
local l=ah.UIElements.Container:FindFirstChild"UIListLayout"
if l then
ao.LayoutOrder=-1
end
end
end
end
end

function ah.SetImage(g,h,i)
ah.Image=h
if i then
ah.ImageSize=i
ak=i
end

if h then
local l=ap and ap.Parent or ah.UIElements.Container.TitleFrame
if ap then
ap:Destroy()
end

ap=aa.Image(
h,
h,
ah.UICorner-3,
ag.Window.Folder,
"Image",
not ah.Color and true or false
)
if ap then
if typeof(ah.Color)=="string"and not string.find(ah.Image,"rbxthumb")then
ap.ImageLabel.ImageColor3=
GetTextColorForHSB(Color3.fromHex(aa.Colors[ah.Color]))
elseif typeof(ah.Color)=="Color3"and not string.find(ah.Image,"rbxthumb")then
ap.ImageLabel.ImageColor3=GetTextColorForHSB(ah.Color)
end

ap.Visible=true
ap.Parent=l
ap.LayoutOrder=-99

ap.Size=UDim2.new(0,ak,0,ak)
an=ah.ImageSize+ah.UIPadding
end
else
if ap then
ap.Visible=true
end
an=0
end

ah.UIElements.Container.TitleFrame.TitleFrame.Size=UDim2.new(1,-an,1,0)
end

function ah.Destroy(g)
d:Destroy()
end

function ah.Lock(g,h)
am=false
av.Active=true
av.Visible=true
at.Text=h or"Locked"
end

function ah.Unlock(g)
am=true
av.Active=false
av.Visible=false
end

function ah.Highlight(g)
local h=ab("UIGradient",{
Color=ColorSequence.new{
ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
ColorSequenceKeypoint.new(0.5,Color3.new(1,1,1)),
ColorSequenceKeypoint.new(1,Color3.new(1,1,1)),
},
Transparency=NumberSequence.new{
NumberSequenceKeypoint.new(0,1),
NumberSequenceKeypoint.new(0.1,0.9),
NumberSequenceKeypoint.new(0.5,0.3),
NumberSequenceKeypoint.new(0.9,0.9),
NumberSequenceKeypoint.new(1,1),
},
Rotation=0,
Offset=Vector2.new(-1,0),
Parent=ax,
})

local i=ab("UIGradient",{
Color=ColorSequence.new{
ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
ColorSequenceKeypoint.new(0.5,Color3.new(1,1,1)),
ColorSequenceKeypoint.new(1,Color3.new(1,1,1)),
},
Transparency=NumberSequence.new{
NumberSequenceKeypoint.new(0,1),
NumberSequenceKeypoint.new(0.15,0.8),
NumberSequenceKeypoint.new(0.5,0.1),
NumberSequenceKeypoint.new(0.85,0.8),
NumberSequenceKeypoint.new(1,1),
},
Rotation=0,
Offset=Vector2.new(-1,0),
Parent=ay,
})

ax.ImageTransparency=0.65
ay.ImageTransparency=0.88

ad(h,0.75,{
Offset=Vector2.new(1,0),
}):Play()

ad(i,0.75,{
Offset=Vector2.new(1,0),
}):Play()

task.spawn(function()
task.wait(0.75)
ax.ImageTransparency=1
ay.ImageTransparency=1
h:Destroy()
i:Destroy()
end)
end

function ah.UpdateShape(g)
if ag.Window.NewElements then
local h=aa:GetElementPosition(
g.Elements,
ah.Index,
ag.ParentConfig.ParentTable.__type=="HStack"or ag.ParentConfig.ParentTable.__type=="Group"
)

if h and d then
f:SetType(h)
aw:SetType(h)
az:SetType(h)

b:SetType(h)

end
end
end

return ah
end end function a.D()

local aa=a.load'd'
local ab=aa.New

local ac={}

local ad=a.load'm'.New

function ac.New(ae,af)
af.Hover=false
af.TextOffset=0
af.ParentConfig=af
af.IsButtons=af.Buttons and#af.Buttons>0 and true or false

local ag={
__type="Paragraph",
Title=af.Title or"Paragraph",
Desc=af.Desc or nil,

Locked=af.Locked or false,
}
local ah=a.load'C'(af)

ag.ParagraphFrame=ah
if af.Buttons and#af.Buttons>0 then
local ai=ab("Frame",{
Size=UDim2.new(1,0,0,38),
BackgroundTransparency=1,
AutomaticSize="Y",
Parent=ah.UIElements.Container,
},{
ab("UIListLayout",{
Padding=UDim.new(0,10),
FillDirection="Vertical",
}),
})

for aj,ak in next,af.Buttons do
local al=ad(
ak.Title,
ak.Icon,
ak.Callback,
ak.Variant or"White",
ai,
nil,
nil,
af.Window.NewElements and 999 or 10
)
al.Size=UDim2.new(1,0,0,38)

end
end

return ag.__type,ag
end

return ac end function a.E()

local aa=a.load'd'local ab=
aa.New

local ac={}

function ac.New(ad,ae)
local af={
__type="Button",
Title=ae.Title or"Button",
Desc=ae.Desc or nil,
Icon=ae.Icon or"mouse-pointer-click",
IconThemed=ae.IconThemed or false,
IconColor=ae.IconColor or nil,
Color=ae.Color,
Justify=ae.Justify or"Between",
IconAlign=ae.IconAlign or"Right",
Locked=ae.Locked or false,
LockedTitle=ae.LockedTitle,
Callback=ae.Callback or function()end,
UIElements={},
}

local ag=true

af.ButtonFrame=a.load'C'{
Title=af.Title,
Desc=af.Desc,
Parent=ae.Parent,

Window=ae.Window,
Color=af.Color,
Justify=af.Justify,
TextOffset=20,
Hover=true,
Scalable=true,
Tab=ae.Tab,
Index=ae.Index,
ElementTable=af,
ParentConfig=ae,
Size=ae.Size,
Tags=ae.Tags,
}

af.UIElements.ButtonIcon=aa.Image(
af.Icon,
af.Icon,
0,
ae.Window.Folder,
"Button",
not(af.Color or af.IconColor)and true or nil,
af.IconThemed
)

if af.IconColor then
af.UIElements.ButtonIcon.ImageLabel.ImageColor3=af.IconColor
end

af.UIElements.ButtonIcon.Size=UDim2.new(0,20,0,20)
af.UIElements.ButtonIcon.Parent=af.Justify=="Between"and af.ButtonFrame.UIElements.Main
or af.ButtonFrame.UIElements.Container.TitleFrame
af.UIElements.ButtonIcon.LayoutOrder=af.IconAlign=="Left"and-99999 or 99999
af.UIElements.ButtonIcon.AnchorPoint=Vector2.new(1,0.5)
af.UIElements.ButtonIcon.Position=UDim2.new(1,0,0.5,0)

af.ButtonFrame:Colorize(af.UIElements.ButtonIcon.ImageLabel,"ImageColor3")

function af.Lock(ah)
af.Locked=true
ag=false
return af.ButtonFrame:Lock(af.LockedTitle)
end
function af.Unlock(ah)
af.Locked=false
ag=true
return af.ButtonFrame:Unlock()
end

if af.Locked then
af:Lock()
end

aa.AddSignal(af.ButtonFrame.UIElements.Main.MouseButton1Click,function()
if ag then
task.spawn(function()
aa.SafeCallback(af.Callback)
end)
end
end)
return af.__type,af
end

return ac end function a.F()

local aa={}

local ab=a.load'd'
local ac=ab.New
local ad=ab.Tween

local ae=game:GetService"UserInputService"

function aa.New(af,ag,ah,ai,aj,ak,al)
local am={
GlassSpritesheet={
Id="rbxassetid://77297718671545",
MirroredId="rbxassetid://92258969882244",
Size=Vector2.new(102,128),
Total=80,
Cols=10,
},
}

function am.GetGlassFrame(an,ao:number):(string,Vector2,Vector2)
local ap=am.GlassSpritesheet
local aq:number

if ao<=0.4 then
aq=math.floor((ao/0.4)*(ap.Total-1))
elseif ao<0.6 then
aq=ap.Total-1
else
aq=math.floor(((ao-0.6)/0.4)*(ap.Total-1))
end

aq=math.clamp(aq,0,ap.Total-1)

local ar=ao>=0.6
if ar then
aq=(ap.Total-1)-aq
end

local as=ar and ap.MirroredId or ap.Id

return as,ap.Size,Vector2.new((aq%ap.Cols)*ap.Size.X,math.floor(aq/ap.Cols)*ap.Size.Y)
end

local an=12
local ao
if ag and ag~=""then
ao=ac("ImageLabel",{
Size=UDim2.new(0,13,0,13),
BackgroundTransparency=1,
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
Image=ab.Icon(ag)[1],
ImageRectOffset=ab.Icon(ag)[2].ImageRectPosition,
ImageRectSize=ab.Icon(ag)[2].ImageRectSize,
ImageTransparency=1,
ImageColor3=Color3.new(0,0,0),
})
end

local ap=ac("Frame",{
Size=UDim2.new(0,2,0,26),
BackgroundTransparency=1,
Parent=ai,
})

local aq=ab.NewRoundFrame(an,"Squircle",{
ImageTransparency=0.85,
ThemeTag={
ImageColor3="Text",
},
Parent=ap,
Size=UDim2.new(0,ak and(52)or(40.8),0,24),
AnchorPoint=Vector2.new(1,0.5),
Position=UDim2.new(0,0,0.5,0),
Name="ToggleFrame",
},{
ab.NewRoundFrame(an,"Squircle",{
Size=UDim2.new(1,0,1,0),
Name="Layer",
ThemeTag={
ImageColor3="Toggle",
},
ImageTransparency=1,
}),
ab.NewRoundFrame(an,"SquircleOutline",{
Size=UDim2.new(1,0,1,0),
Name="Stroke",
ImageColor3=Color3.new(1,1,1),
ImageTransparency=1,
},{
ac("UIGradient",{
Rotation=90,
Transparency=NumberSequence.new{
NumberSequenceKeypoint.new(0,0),
NumberSequenceKeypoint.new(1,1),
},
}),
}),

ab.NewRoundFrame(an,"Squircle",{
Size=UDim2.new(0,ak and 30 or 20,0,20),
Position=UDim2.new(0,2,0.5,0),
AnchorPoint=Vector2.new(0,0.5),
ImageTransparency=1,
Name="Frame",
},{
ab.NewRoundFrame(an,"Squircle",{
Size=UDim2.new(1,0,1,0),
ImageTransparency=0,
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
Name="Bar",
},{
ab.New("Frame",{
Size=UDim2.new(1,0,1,0),
BackgroundColor3=Color3.new(1,1,1),
Name="Highlight",
BackgroundTransparency=1,
},{
ab.NewRoundFrame(9999,"SquircleGlass",{
Size=UDim2.new(1,1,1,1),
ImageColor3=Color3.new(1,1,1),
Name="SquircleGlass",
ImageTransparency=0.5,
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
}),
ab.NewRoundFrame(an,"Squircle",{
Size=UDim2.new(1,0,1,0),
Name="GlassBackground",
ImageTransparency=0,
ThemeTag={
ImageColor3="ElementBackground",
},
ZIndex=-1,
}),
ac("ImageLabel",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
Name="Glass",
ImageTransparency=0,
},{
ac("UICorner",{
CornerRadius=UDim.new(1,0),
}),
}),

ab.NewRoundFrame(an,"Squircle",{
Size=UDim2.new(1,0,1,0),
Name="BarOverlay",
ThemeTag={
ImageColor3="ToggleBar",
},
ZIndex=999,
}),
}),
ao,
ac("UIScale",{
Scale=1,
}),
}),
}),
ac("TextButton",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
Name="Hitbox",
Text="",
}),
})

local ar
local as

local at=ak and 30 or 20
local au=aq.Size.X.Offset

function am.Set(av,aw,ax,ay)
if not ay then
if aw then
ad(aq.Frame,0.35,{
Position=UDim2.new(0,au-at-2,0.5,0),
},Enum.EasingStyle.Back,Enum.EasingDirection.Out):Play()
ab.SetThemeTag(aq.Frame.Bar.Highlight.Glass,{ImageColor3="Toggle"},0.15)

ad(
aq.Frame.Bar.Highlight.Glass,
0.15,
{ImageTransparency=0},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
else
ad(aq.Frame,0.35,{
Position=UDim2.new(0,2,0.5,0),
},Enum.EasingStyle.Back,Enum.EasingDirection.Out):Play()
ab.SetThemeTag(aq.Frame.Bar.Highlight.Glass,{ImageColor3="Text"},0.15)
ad(
aq.Frame.Bar.Highlight.Glass,
0.15,
{ImageTransparency=0.85},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
end
else
if aw then
aq.Frame.Position=UDim2.new(0,au-at-2,0.5,0)
else
aq.Frame.Position=UDim2.new(0,2,0.5,0)
end
end

if aw then
ad(aq.Layer,0.1,{
ImageTransparency=0,
}):Play()
ab.SetThemeTag(aq.Frame.Bar.Highlight.Glass,{ImageColor3="Toggle"},0.1)
ad(
aq.Frame.Bar.Highlight.Glass,
0.1,
{ImageTransparency=0},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()

if ao then
ad(ao,0.1,{
ImageTransparency=0,
}):Play()
end

local az,aA,aB=am:GetGlassFrame(1)

aq.Frame.Bar.Highlight.Glass.Image=az
aq.Frame.Bar.Highlight.Glass.ImageRectSize=aA
aq.Frame.Bar.Highlight.Glass.ImageRectOffset=aB
else
ad(aq.Layer,0.1,{
ImageTransparency=1,
}):Play()
ab.SetThemeTag(aq.Frame.Bar.Highlight.Glass,{ImageColor3="Text"},0.1)
ad(
aq.Frame.Bar.Highlight.Glass,
0.1,
{ImageTransparency=0.85},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()

if ao then
ad(ao,0.1,{
ImageTransparency=1,
}):Play()
end

local az,aA,aB=am:GetGlassFrame(0)

aq.Frame.Bar.Highlight.Glass.Image=az
aq.Frame.Bar.Highlight.Glass.ImageRectSize=aA
aq.Frame.Bar.Highlight.Glass.ImageRectOffset=aB
end

ax=ax~=false

task.spawn(function()
if aj and ax then
ab.SafeCallback(aj,aw)
end
end)
end

function am.Animate(av,aw,ax)
if not al.Window.IsToggleDragging then
al.Window.IsToggleDragging=true

local ay=aw.Position.X
local az=aw.Position.Y
local aA=aq.Frame.Position.X.Offset
local aB=false
local b=false

ad(
aq.Frame.Bar.UIScale,
0.28,
{Scale=1.5},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
ad(
aq.Frame.Bar.Highlight.BarOverlay,
0.28,
{ImageTransparency=0.86},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()

if ar then
ar:Disconnect()
end

ar=ae.InputChanged:Connect(function(d)
if not al.Window.IsToggleDragging then
return
end
if
d.UserInputType~=Enum.UserInputType.MouseMovement
and d.UserInputType~=Enum.UserInputType.Touch
then
return
end
if aB then
return
end

local f=math.abs(d.Position.X-ay)
math.abs(d.Position.Y-az)

if not b and f>8 then
b=true
end

local g=d.Position.X-ay
local h=math.max(2,math.min(aA+g,au-at-2))

local i=math.clamp((h-2)/(au-at-4),0,1)

local l,m,p=am:GetGlassFrame(i)
aq.Frame.Bar.Highlight.Glass.Image=l
aq.Frame.Bar.Highlight.Glass.ImageRectSize=m
aq.Frame.Bar.Highlight.Glass.ImageRectOffset=p

ad(aq.Frame,0.12,{
Position=UDim2.new(0,h,0.5,0),
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end)

if as then
as:Disconnect()
end

as=ae.InputEnded:Connect(function(d)
if not al.Window.IsToggleDragging then
return
end
if
d.UserInputType~=Enum.UserInputType.MouseButton1
and d.UserInputType~=Enum.UserInputType.Touch
then
return
end

al.Window.IsToggleDragging=false

if ar then
ar:Disconnect()
ar=nil
end
if as then
as:Disconnect()
as=nil
end

al.WindUI.CurrentInput=nil

if aB then
return
end

if not b then
ax:Set(not ax.Value,true,false)
else
local f=aq.Frame.Position.X.Offset
local g=f+at/2
local h=g>au/2
ax:Set(h,true,false)
end

ad(
aq.Frame.Bar.UIScale,
0.23,
{Scale=1},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
ad(
aq.Frame.Bar.Highlight.BarOverlay,
0.23,
{ImageTransparency=0},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
end)
end
end

return ap,am
end

return aa end function a.G()

local aa={}

local ab=a.load'd'local ac=
ab.New
local ad=ab.Tween

function aa.New(ae,af,ag,ah,ai,aj)
local ak={}

af=af or"sfsymbols:checkmark"

local al=9

local am=ab.Image(
af,
af,
0,
(aj and aj.Window.Folder or"Temp"),
"Checkbox",
true,
false,
"CheckboxIcon"
)
am.Size=UDim2.new(1,-26+ag,1,-26+ag)
am.AnchorPoint=Vector2.new(0.5,0.5)
am.Position=UDim2.new(0.5,0,0.5,0)

local an=ab.NewRoundFrame(al,"Squircle",{
ImageTransparency=.85,
ThemeTag={
ImageColor3="Text"
},
Parent=ah,
Size=UDim2.new(0,26,0,26),
},{
ab.NewRoundFrame(al,"Squircle",{
Size=UDim2.new(1,0,1,0),
Name="Layer",
ThemeTag={
ImageColor3="Checkbox",
},
ImageTransparency=1,
}),
ab.NewRoundFrame(al,"Glass-1.4",{
Size=UDim2.new(1,0,1,0),
Name="Stroke",
ThemeTag={
ImageColor3="CheckboxBorder",
ImageTransparency="CheckboxBorderTransparency",
},
},{

}),

am,
},true)

function ak.Set(ao,ap)
if ap then
ad(an.Layer,0.06,{
ImageTransparency=0,
}):Play()

ad(am.ImageLabel,0.06,{
ImageTransparency=0,
}):Play()
else
ad(an.Layer,0.05,{
ImageTransparency=1,
}):Play()

ad(am.ImageLabel,0.06,{
ImageTransparency=1,
}):Play()
end

task.spawn(function()
if ai then
ab.SafeCallback(ai,ap)
end
end)
end

return an,ak
end

return aa end function a.H()
local aa=a.load'd'local ab=
aa.New local ac=
aa.Tween

local ad=a.load'F'.New
local ae=a.load'G'.New

local af={}

function af.New(ag,ah)
local ai={
__type="Toggle",
Title=ah.Title or"Toggle",
Desc=ah.Desc or nil,
Locked=ah.Locked or false,
LockedTitle=ah.LockedTitle,
Value=ah.Value,
Icon=ah.Icon or nil,
IconSize=ah.IconSize or 23,
Type=ah.Type or"Toggle",
Callback=ah.Callback or function()end,
UIElements={},
}
ai.ToggleFrame=a.load'C'{
Title=ai.Title,
Desc=ai.Desc,

Window=ah.Window,
Parent=ah.Parent,
TextOffset=(52),
Hover=false,
Tab=ah.Tab,
Index=ah.Index,
ElementTable=ai,
ParentConfig=ah,
Tags=ah.Tags,
}

local aj=true

if ai.Value==nil then
ai.Value=false
end

function ai.Lock(ak)
ai.Locked=true
aj=false
return ai.ToggleFrame:Lock(ai.LockedTitle)
end
function ai.Unlock(ak)
ai.Locked=false
aj=true
return ai.ToggleFrame:Unlock()
end

if ai.Locked then
ai:Lock()
end

local ak=ai.Value

local al,am
if ai.Type=="Toggle"then
al,am=ad(
ak,
ai.Icon,
ai.IconSize,
ai.ToggleFrame.UIElements.Main,
ai.Callback,
ah.Window.NewElements,
ah
)
elseif ai.Type=="Checkbox"then
al,am=ae(
ak,
ai.Icon,
ai.IconSize,
ai.ToggleFrame.UIElements.Main,
ai.Callback,
ah
)
else
error("Unknown Toggle Type: "..tostring(ai.Type))
end

al.AnchorPoint=Vector2.new(1,ah.Window.NewElements and 0 or 0.5)
al.Position=UDim2.new(1,0,ah.Window.NewElements and 0 or 0.5,0)

function ai.Set(an,ao,ap,aq)
if aj then
am:Set(ao,ap,aq or false)
ak=ao
ai.Value=ao
end
end

ai:Set(ak,false,ah.Window.NewElements)

local an=ah.WindUI.GenerateGUID()

if ah.Window.NewElements and am.Animate then
if ai.Type=="Toggle"then
aa.AddSignal(al.ToggleFrame.Hitbox.InputBegan,function(ao)
if
not ah.Window.IsToggleDragging
and(
ao.UserInputType==Enum.UserInputType.MouseButton1
or ao.UserInputType==Enum.UserInputType.Touch
)
then
if ah.WindUI.CurrentInput and ah.WindUI.CurrentInput~=an then
return
end

ah.WindUI.CurrentInput=an
am:Animate(ao,ai)
end
end)
end

else
if ai.Type=="Toggle"then
aa.AddSignal(al.ToggleFrame.Hitbox.MouseButton1Click,function()
ai:Set(not ai.Value,nil,ah.Window.NewElements)
end)
elseif ai.Type=="Checkbox"then
aa.AddSignal(al.MouseButton1Click,function()
ai:Set(not ai.Value,nil,ah.Window.NewElements)
end)
end
end

return ai.__type,ai
end

return af end function a.I()

local aa=(cloneref or clonereference or function(aa)
return aa
end)

local ac=aa(game:GetService"UserInputService")
local ad=aa(game:GetService"RunService")

local ae=a.load'd'
local af=ae.New
local ag=ae.Tween

local ah={}

local ai=false

function ah.New(aj,ak)
local al={
__type="Slider",
Title=ak.Title or nil,
Desc=ak.Desc or nil,
Locked=ak.Locked or nil,
LockedTitle=ak.LockedTitle,
Value=ak.Value or{},
Icons=ak.Icons or nil,
IsTooltip=ak.IsTooltip or false,
IsTextbox=ak.IsTextbox,
Step=ak.Step or 1,
Callback=ak.Callback or function()end,
UIElements={},
IsFocusing=false,

Width=ak.Width or 130,
TextBoxWidth=ak.Window.NewElements and 40 or 30,
ThumbSize=13,
IconSize=26,
}
if al.Icons=={}then
al.Icons={
From="sfsymbols:sunMinFill",
To="sfsymbols:sunMaxFill",
}
end
if al.IsTextbox==nil and al.Title==nil then
al.IsTextbox=false
else
al.IsTextbox=al.IsTextbox~=false
end

local am
local an
local ao
local ap=al.Value.Default or al.Value.Min or 0

local aq=ap
local ar=(ap-(al.Value.Min or 0))/((al.Value.Max or 100)-(al.Value.Min or 0))

local as=true
local at=al.Step%1~=0

local function FormatValue(au)
if at then
return tonumber(string.format("%.2f",au))
end
return math.floor(au+0.5)
end

local function CalculateValue(au)
if at then
return math.floor(au/al.Step+0.5)*al.Step
else
return math.floor(au/al.Step+0.5)*al.Step
end
end

local au,av
local aw=32
if al.Icons then
if al.Icons.From then
au=ae.Image(
al.Icons.From,
al.Icons.From,
0,
ak.Window.Folder,
"SliderIconFrom",
true,
true,
"SliderIconFrom"
)
au.Size=UDim2.new(0,al.IconSize,0,al.IconSize)
aw=aw+al.IconSize-2
end
if al.Icons.To then
av=ae.Image(
al.Icons.To,
al.Icons.To,
0,
ak.Window.Folder,
"SliderIconTo",
true,
true,
"SliderIconTo"
)
av.Size=UDim2.new(0,al.IconSize,0,al.IconSize)
aw=aw+al.IconSize-2
end
end
al.SliderFrame=a.load'C'{
Title=al.Title,
Desc=al.Desc,
Parent=ak.Parent,
TextOffset=al.Width,
Hover=false,
Tab=ak.Tab,
Index=ak.Index,
Window=ak.Window,
ElementTable=al,
ParentConfig=ak,
Tags=ak.Tags,
}

al.UIElements.SliderIcon=ae.NewRoundFrame(99,"Squircle",{
ImageTransparency=0.95,
Size=UDim2.new(1,not al.IsTextbox and-aw or(-al.TextBoxWidth-8),0,4),
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
Name="Frame",
ThemeTag={
ImageColor3="Text",
},
},{
ae.NewRoundFrame(99,"Squircle",{
Name="Frame",
Size=UDim2.new(ar,0,1,0),
ImageTransparency=0.1,
ThemeTag={
ImageColor3="Slider",
},
},{
ae.NewRoundFrame(99,"Squircle",{
Size=UDim2.new(
0,
ak.Window.NewElements and(al.ThumbSize*2)or(al.ThumbSize+2),
0,
ak.Window.NewElements and(al.ThumbSize+4)or(al.ThumbSize+2)
),
Position=UDim2.new(1,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
ThemeTag={
ImageColor3="SliderThumb",
},
Name="Thumb",
},{
ae.NewRoundFrame(999,"SquircleGlass",{
Size=UDim2.new(1,0,1,0),
ImageColor3=Color3.new(1,1,1),
Name="Highlight",
ImageTransparency=0.5,
}),
}),
}),
})

al.UIElements.SliderContainer=af("Frame",{
Size=UDim2.new(al.Title==nil and 1 or 0,al.Title==nil and 0 or al.Width,0,0),
AutomaticSize="Y",
Position=UDim2.new(1,al.IsTextbox and(ak.Window.NewElements and-16 or 0)or 0,0.5,0),
AnchorPoint=Vector2.new(1,0.5),
BackgroundTransparency=1,
Parent=al.SliderFrame.UIElements.Main,
},{
af("UIListLayout",{
Padding=UDim.new(0,al.Title~=nil and 8 or 12),
FillDirection="Horizontal",
VerticalAlignment="Center",
HorizontalAlignment=al.Icons
and(al.Icons.From and(al.Icons.To and"Center"or"Left")or al.Icons.To and"Right")
or"Center",
}),
au,
al.UIElements.SliderIcon,
av,
af("TextBox",{
Size=UDim2.new(0,al.TextBoxWidth,0,0),
TextXAlignment="Left",
Text=FormatValue(ap),
ThemeTag={
TextColor3="Text",
},
TextTransparency=0.4,
AutomaticSize="Y",
TextSize=15,
FontFace=Font.new(ae.Font,Enum.FontWeight.Medium),
BackgroundTransparency=1,
LayoutOrder=-1,
Visible=al.IsTextbox,
}),
})

local ax
if al.IsTooltip then
ax=a.load'B'.New(
ap,
al.UIElements.SliderIcon.Frame.Thumb,
true,
"Secondary",
"Small",
false
)
ax.Container.AnchorPoint=Vector2.new(0.5,1)
ax.Container.Position=UDim2.new(0.5,0,0,-8)
end

function al.Lock(ay)
al.Locked=true
as=false
return al.SliderFrame:Lock(al.LockedTitle)
end
function al.Unlock(ay)
al.Locked=false
as=true
return al.SliderFrame:Unlock()
end

if al.Locked then
al:Lock()
end

local ay=ak.Tab.UIElements.ContainerFrame
al.UIElements.SliderContainer.Destroying:Connect(function()
if an then an:Disconnect() end
if ao then ao:Disconnect() end
end)

function al.Set(az,aA,aB)
if as then
if
not al.IsFocusing
and not ai
and(
not aB
or(
aB.UserInputType==Enum.UserInputType.MouseButton1
or aB.UserInputType==Enum.UserInputType.Touch
)
)
then
if aB then
am=(aB.UserInputType==Enum.UserInputType.Touch)
ay.ScrollingEnabled=false
ai=true

local b=am and aB.Position.X or ac:GetMouseLocation().X
local d=math.clamp(
(b-al.UIElements.SliderIcon.AbsolutePosition.X)
/al.UIElements.SliderIcon.AbsoluteSize.X,
0,
1
)
aA=CalculateValue(al.Value.Min+d*(al.Value.Max-al.Value.Min))
aA=math.clamp(aA,al.Value.Min or 0,al.Value.Max or 100)

if aA~=aq then
ag(al.UIElements.SliderIcon.Frame,0.05,{Size=UDim2.new(d,0,1,0)}):Play()
al.UIElements.SliderContainer.TextBox.Text=FormatValue(aA)
if ax then
ax.TitleFrame.Text=FormatValue(aA)
end
al.Value.Default=FormatValue(aA)
aq=aA
ae.SafeCallback(al.Callback,FormatValue(aA))
end

an=ad.RenderStepped:Connect(function()
local f=am and aB.Position.X or ac:GetMouseLocation().X
local g=math.clamp(
(f-al.UIElements.SliderIcon.AbsolutePosition.X)
/al.UIElements.SliderIcon.AbsoluteSize.X,
0,
1
)
aA=CalculateValue(al.Value.Min+g*(al.Value.Max-al.Value.Min))

if aA~=aq then
ag(al.UIElements.SliderIcon.Frame,0.05,{Size=UDim2.new(g,0,1,0)}):Play()
al.UIElements.SliderContainer.TextBox.Text=FormatValue(aA)
if ax then
ax.TitleFrame.Text=FormatValue(aA)
end
al.Value.Default=FormatValue(aA)
aq=aA
ae.SafeCallback(al.Callback,FormatValue(aA))
end
end)

ao=ac.InputEnded:Connect(function(f)
if
(
f.UserInputType==Enum.UserInputType.MouseButton1
or f.UserInputType==Enum.UserInputType.Touch
)and aB==f
then
an:Disconnect()
ao:Disconnect()
ai=false
ay.ScrollingEnabled=true

ak.WindUI.CurrentInput=nil

if ak.Window.NewElements then
ag(al.UIElements.SliderIcon.Frame.Thumb,0.2,{
ImageTransparency=0,
Size=UDim2.new(
0,
ak.Window.NewElements and(al.ThumbSize*2)or(al.ThumbSize+2),
0,
ak.Window.NewElements and(al.ThumbSize+4)or(al.ThumbSize+2)
),
},Enum.EasingStyle.Quint,Enum.EasingDirection.InOut):Play()
end
if ax then
ax:Close(false)
end
end
end)
else
aA=math.clamp(aA,al.Value.Min or 0,al.Value.Max or 100)

local b=math.clamp(
(aA-(al.Value.Min or 0))/((al.Value.Max or 100)-(al.Value.Min or 0)),
0,
1
)
aA=CalculateValue(al.Value.Min+b*(al.Value.Max-al.Value.Min))

if aA~=aq then
ag(al.UIElements.SliderIcon.Frame,0.05,{Size=UDim2.new(b,0,1,0)}):Play()
al.UIElements.SliderContainer.TextBox.Text=FormatValue(aA)
if ax then
ax.TitleFrame.Text=FormatValue(aA)
end
al.Value.Default=FormatValue(aA)
aq=aA
ae.SafeCallback(al.Callback,FormatValue(aA))
end
end
end
end
end

function al.SetMax(az,aA)
al.Value.Max=aA

local aB=tonumber(al.Value.Default)or aq
if aB>aA then
al:Set(aA)
else
local b=
math.clamp((aB-(al.Value.Min or 0))/(aA-(al.Value.Min or 0)),0,1)
ag(al.UIElements.SliderIcon.Frame,0.1,{Size=UDim2.new(b,0,1,0)}):Play()
end
end

function al.SetMin(az,aA)
al.Value.Min=aA

local aB=tonumber(al.Value.Default)or aq
if aB<aA then
al:Set(aA)
else
local b=math.clamp((aB-aA)/((al.Value.Max or 100)-aA),0,1)
ag(al.UIElements.SliderIcon.Frame,0.1,{Size=UDim2.new(b,0,1,0)}):Play()
end
end

ae.AddSignal(al.UIElements.SliderContainer.TextBox.FocusLost,function(az)
local aA=tonumber(al.UIElements.SliderContainer.TextBox.Text)
if aA then
al:Set(aA)
else
al.UIElements.SliderContainer.TextBox.Text=FormatValue(aq)
if ax then
ax.TitleFrame.Text=FormatValue(aq)
end
end
end)

local az=ak.WindUI.GenerateGUID()

ae.AddSignal(al.UIElements.SliderContainer.InputBegan,function(aA)
if al.Locked or ai then
return
end
if
aA.UserInputType==Enum.UserInputType.MouseButton1
or aA.UserInputType==Enum.UserInputType.Touch
then
if ak.WindUI.CurrentInput and ak.WindUI.CurrentInput~=az then
return
end
ak.WindUI.CurrentInput=az

al:Set(ap,aA)

if ak.Window.NewElements then
ag(al.UIElements.SliderIcon.Frame.Thumb,0.24,{
ImageTransparency=0.85,
Size=UDim2.new(
0,
(ak.Window.NewElements and(al.ThumbSize*2)or al.ThumbSize)+8,
0,
al.ThumbSize+8
),
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end
if ax then
ax:Open()
end

end
end)

return al.__type,al
end

return ah end function a.M()

local aa=a.load'd'
local ae=aa.New

local af={}

function af.New(ag,ah)
local ai=ae("Frame",{
Size=ah.ParentType~="Group"and UDim2.new(1,0,0,1)or UDim2.new(0,1,1,0),
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
BackgroundTransparency=.9,
ThemeTag={
BackgroundColor3="Text"
}
})
local aj=ae("Frame",{
Parent=ah.Parent,
Size=ah.ParentType~="Group"and UDim2.new(1,-7,0,7)or UDim2.new(0,7,1,-7),
BackgroundTransparency=1,
},{
ai
})

return"Divider",{__type="Divider",ElementFrame=aj}
end

return af end function a.N()
local aa={}

local ae=(cloneref or clonereference or function(ae)
return ae
end)

local af=ae(game:GetService"UserInputService")
local ag=ae(game:GetService"Players").LocalPlayer:GetMouse()
local ah=ae(game:GetService"Workspace").CurrentCamera local ai=

workspace.CurrentCamera

local aj=a.load'n'.New

local ak=a.load'd'
local al=ak.New
local am=ak.Tween

local an=0.67

function aa.New(ao,ap,aq,ar)
local as={}

if not ap.Callback then
ar="Menu"
end

ap.UIElements.UIListLayout=al("UIListLayout",{
Padding=UDim.new(0,aq.MenuPadding/1.5),
FillDirection="Vertical",
HorizontalAlignment="Center",
})

ap.UIElements.Menu=ak.NewRoundFrame(aq.MenuCorner,"Squircle",{
ThemeTag={
ImageColor3="DropdownBackground",
},
ImageTransparency=1,
Size=UDim2.new(1,0,1,0),
AnchorPoint=Vector2.new(1,0),
Position=UDim2.new(1,0,0,0),
},{
al("UIPadding",{
PaddingTop=UDim.new(0,aq.MenuPadding),
PaddingLeft=UDim.new(0,aq.MenuPadding),
PaddingRight=UDim.new(0,aq.MenuPadding),
PaddingBottom=UDim.new(0,aq.MenuPadding),
}),
al("UIListLayout",{
FillDirection="Vertical",
Padding=UDim.new(0,aq.MenuPadding),
}),
al("Frame",{
BackgroundTransparency=1,
Size=UDim2.new(1,0,1,ap.SearchBarEnabled and-aq.MenuPadding-aq.SearchBarHeight),

ClipsDescendants=true,
LayoutOrder=999,
Name="Frame",
},{
al("UICorner",{
CornerRadius=UDim.new(0,aq.MenuCorner-aq.MenuPadding),
}),
al("ScrollingFrame",{
Size=UDim2.new(1,0,1,0),
ScrollBarThickness=0,
ScrollingDirection="Y",
AutomaticCanvasSize="Y",
CanvasSize=UDim2.new(0,0,0,0),
BackgroundTransparency=1,
ScrollBarImageTransparency=1,
},{
ap.UIElements.UIListLayout,
}),
}),
})

ap.UIElements.MenuCanvas=al("Frame",{
Size=UDim2.new(0,ap.MenuWidth,0,300),
BackgroundTransparency=1,
Position=UDim2.new(-10,0,-10,0),
Visible=false,
Active=false,

Parent=ao.WindUI.DropdownGui,
AnchorPoint=Vector2.new(1,0),
},{
ap.UIElements.Menu,
al("UISizeConstraint",{
MinSize=Vector2.new(170,0),
MaxSize=Vector2.new(300,400),
}),
})

local function RecalculateCanvasSize()
ap.UIElements.Menu.Frame.ScrollingFrame.CanvasSize=
UDim2.fromOffset(0,ap.UIElements.UIListLayout.AbsoluteContentSize.Y)
end

local function RecalculateListSize()
local at=ao.WindUI.DropdownGui.AbsoluteSize.Y

local au=ap.UIElements.UIListLayout.AbsoluteContentSize.Y/ao.UIScale
local av=ap.SearchBarEnabled and(aq.SearchBarHeight+(aq.MenuPadding*3))
or(aq.MenuPadding*2)
local aw=au+av

if aw>at then
ap.UIElements.MenuCanvas.Size=
UDim2.fromOffset(ap.UIElements.MenuCanvas.AbsoluteSize.X,at)
else
ap.UIElements.MenuCanvas.Size=
UDim2.fromOffset(ap.UIElements.MenuCanvas.AbsoluteSize.X,aw)
end
end

function UpdatePosition()
local at=ap.UIElements.Dropdown or ap.DropdownFrame.UIElements.Main
local au=ap.UIElements.MenuCanvas

local av=ah.ViewportSize.Y
-(at.AbsolutePosition.Y+at.AbsoluteSize.Y)
-aq.MenuPadding
-54
local aw=au.AbsoluteSize.Y+aq.MenuPadding

local ax=-54
if av<aw then
ax=aw-av-54
end

au.Position=UDim2.new(
0,
at.AbsolutePosition.X+at.AbsoluteSize.X,
0,
at.AbsolutePosition.Y+at.AbsoluteSize.Y-ax+(aq.MenuPadding*2)
)
end

local at

function as.Display(au)
local av=ap.Values
local aw=""

if ap.Multi then
local ax={}
if typeof(ap.Value)=="table"then
for ay,az in ipairs(ap.Value)do
local aA=typeof(az)=="table"and az.Title or az
ax[aA]=true
end
end

for ay,az in ipairs(av)do
local aA=typeof(az)=="table"and az.Title or az
if ax[aA]then
aw=aw..aA..", "
end
end

if#aw>0 then
aw=aw:sub(1,#aw-2)
end
else
aw=typeof(ap.Value)=="table"and(ap.Value.Title or ap.Value[1])
or ap.Value
or""
end

if ap.UIElements.Dropdown then
ap.UIElements.Dropdown.Frame.Frame.TextLabel.Text=(aw==""and"--"or aw)
end
end

local function Callback(au)
as:Display()
if ap.Locked then
return
end

if ap.Callback then
task.spawn(function()
if ap.Locked then
return
end
ak.SafeCallback(ap.Callback,ap.Value)
end)
else
task.spawn(function()
if ap.Locked then
return
end
ak.SafeCallback(au)
end)
end
end

function as.LockValues(au,av)
if not av then
return
end

for aw,ax in next,ap.Tabs do
if ax and ax.UIElements and ax.UIElements.TabItem then
local ay=ax.Name
local az=false

for aA,aB in next,av do
if ay==aB then
az=true
break
end
end

if az then
am(ax.UIElements.TabItem,0.1,{ImageTransparency=1}):Play()

am(ax.UIElements.TabItem.Frame.Title.TextLabel,0.1,{TextTransparency=0.6}):Play()
if ax.UIElements.TabIcon then
am(ax.UIElements.TabIcon.ImageLabel,0.1,{ImageTransparency=0.6}):Play()
end

ax.UIElements.TabItem.Active=false
ax.Locked=true
else
if ax.Selected then
am(ax.UIElements.TabItem,0.1,{ImageTransparency=an}):Play()

am(ax.UIElements.TabItem.Frame.Title.TextLabel,0.1,{TextTransparency=0}):Play()
if ax.UIElements.TabIcon then
am(ax.UIElements.TabIcon.ImageLabel,0.1,{ImageTransparency=0}):Play()
end
else
am(ax.UIElements.TabItem,0.1,{ImageTransparency=1}):Play()

am(
ax.UIElements.TabItem.Frame.Title.TextLabel,
0.1,
{TextTransparency=ar=="Dropdown"and 0.4 or 0.05}
):Play()
if ax.UIElements.TabIcon then
am(
ax.UIElements.TabIcon.ImageLabel,
0.1,
{ImageTransparency=ar=="Dropdown"and 0.2 or 0}
):Play()
end
end

ax.UIElements.TabItem.Active=true
ax.Locked=false
end
end
end
end

function as.Refresh(au,av)
if ao.Window.Destroyed then
return
end

for aw,ax in next,ap.UIElements.Menu.Frame.ScrollingFrame:GetChildren()do
if not ax:IsA"UIListLayout"then
ax:Destroy()
end
end

ap.Tabs={}

if ap.SearchBarEnabled then
if not at then
at=aj("Search...","search",ap.UIElements.Menu,nil,function(aw)
for ax,ay in next,ap.Tabs do
if string.find(string.lower(ay.Name),string.lower(aw),1,true)then
ay.UIElements.TabItem.Visible=true
else
ay.UIElements.TabItem.Visible=false
end
RecalculateListSize()
RecalculateCanvasSize()
end
end,true)
at.Size=UDim2.new(1,0,0,aq.SearchBarHeight)
at.Position=UDim2.new(0,0,0,0)
at.Name="SearchBar"
end
end

for aw,ax in next,av do
if ax.Type~="Divider"then
local ay={
Name=typeof(ax)=="table"and ax.Title or ax,
Desc=typeof(ax)=="table"and ax.Desc or nil,
Icon=typeof(ax)=="table"and ax.Icon or nil,
IconSize=typeof(ax)=="table"and ax.IconSize or nil,
Original=ax,
Selected=false,
Locked=typeof(ax)=="table"and ax.Locked or false,
UIElements={},
}
local az
if ay.Icon then
az=ak.Image(ay.Icon,ay.Icon,0,ao.Window.Folder,"Dropdown",true)
az.Size=
UDim2.new(0,ay.IconSize or aq.TabIcon,0,ay.IconSize or aq.TabIcon)
az.ImageLabel.ImageTransparency=ar=="Dropdown"and 0.2 or 0
ay.UIElements.TabIcon=az
end
ay.UIElements.TabItem=ak.NewRoundFrame(
aq.MenuCorner-aq.MenuPadding,
"Squircle",
{
Size=UDim2.new(1,0,0,36),
AutomaticSize=ay.Desc and"Y",
ImageTransparency=1,
Parent=ap.UIElements.Menu.Frame.ScrollingFrame,

ThemeTag={
ImageColor3="DropdownTabBackground",
},
Active=not ay.Locked,
},
{
ak.NewRoundFrame(aq.MenuCorner-aq.MenuPadding,"Glass-1.4",{
Size=UDim2.new(1,0,1,0),
ThemeTag={
ImageColor3="DropdownTabBorder",
},
ImageTransparency=1,
Name="Highlight",
},{

}),
al("Frame",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
},{
al("UIListLayout",{
Padding=UDim.new(0,aq.TabPadding),
FillDirection="Horizontal",
VerticalAlignment="Center",
}),
al("UIPadding",{
PaddingTop=UDim.new(0,aq.TabPadding),
PaddingLeft=UDim.new(0,aq.TabPadding),
PaddingRight=UDim.new(0,aq.TabPadding),
PaddingBottom=UDim.new(0,aq.TabPadding),
}),
al("UICorner",{
CornerRadius=UDim.new(0,aq.MenuCorner-aq.MenuPadding),
}),
az,
al("Frame",{
Size=UDim2.new(1,az and-aq.TabPadding-aq.TabIcon or 0,0,0),
BackgroundTransparency=1,
AutomaticSize="Y",
Name="Title",
},{
al("TextLabel",{
Text=ay.Name,
TextXAlignment="Left",
FontFace=Font.new(ak.Font,Enum.FontWeight.Medium),
ThemeTag={
TextColor3="Text",
BackgroundColor3="Text",
},
TextSize=15,
BackgroundTransparency=1,
TextTransparency=ar=="Dropdown"and 0.4 or 0.05,
LayoutOrder=999,
AutomaticSize="Y",
Size=UDim2.new(1,0,0,0),
}),
al("TextLabel",{
Text=ay.Desc or"",
TextXAlignment="Left",
FontFace=Font.new(ak.Font,Enum.FontWeight.Regular),
ThemeTag={
TextColor3="Text",
BackgroundColor3="Text",
},
TextSize=15,
BackgroundTransparency=1,
TextTransparency=ar=="Dropdown"and 0.6 or 0.35,
LayoutOrder=999,
AutomaticSize="Y",
TextWrapped=true,
Size=UDim2.new(1,0,0,0),
Visible=ay.Desc and true or false,
Name="Desc",
}),
al("UIListLayout",{
Padding=UDim.new(0,aq.TabPadding/3),
FillDirection="Vertical",
}),
}),
}),
},
true
)

if ay.Locked then
ay.UIElements.TabItem.Frame.Title.TextLabel.TextTransparency=0.6
if ay.UIElements.TabIcon then
ay.UIElements.TabIcon.ImageLabel.ImageTransparency=0.6
end
end

if ap.Multi and typeof(ap.Value)=="string"then
for aA,aB in next,ap.Values do
if typeof(aB)=="table"then
if aB.Title==ap.Value then
ap.Value={aB}
end
else
if aB==ap.Value then
ap.Value={ap.Value}
end
end
end
end

if ap.Multi then
local aA=false
if typeof(ap.Value)=="table"then
for aB,b in ipairs(ap.Value)do
local d=typeof(b)=="table"and b.Title or b
if d==ay.Name then
aA=true
break
end
end
end
ay.Selected=aA
else
local aA=typeof(ap.Value)=="table"and ap.Value.Title or ap.Value
ay.Selected=aA==ay.Name
end

if ay.Selected and not ay.Locked then
ay.UIElements.TabItem.ImageTransparency=an

ay.UIElements.TabItem.Frame.Title.TextLabel.TextTransparency=0
if ay.UIElements.TabIcon then
ay.UIElements.TabIcon.ImageLabel.ImageTransparency=0
end
end

ap.Tabs[aw]=ay

as:Display()

if ar=="Dropdown"then
ak.AddSignal(ay.UIElements.TabItem.MouseButton1Click,function()
if ap.Locked or ay.Locked then
return
end

if ap.Multi then
if not ay.Selected then
ay.Selected=true
am(
ay.UIElements.TabItem,
0.1,
{ImageTransparency=an}
):Play()

am(ay.UIElements.TabItem.Frame.Title.TextLabel,0.1,{TextTransparency=0}):Play()
if ay.UIElements.TabIcon then
am(ay.UIElements.TabIcon.ImageLabel,0.1,{ImageTransparency=0}):Play()
end
table.insert(ap.Value,ay.Original)
else
if not ap.AllowNone and#ap.Value==1 then
return
end
ay.Selected=false
am(ay.UIElements.TabItem,0.1,{ImageTransparency=1}):Play()

am(ay.UIElements.TabItem.Frame.Title.TextLabel,0.1,{TextTransparency=0.4}):Play()
if ay.UIElements.TabIcon then
am(ay.UIElements.TabIcon.ImageLabel,0.1,{ImageTransparency=0.2}):Play()
end

for aA,aB in next,ap.Value do
if typeof(aB)=="table"and(aB.Title==ay.Name)or(aB==ay.Name)then
table.remove(ap.Value,aA)
break
end
end
end
else
for aA,aB in next,ap.Tabs do
am(aB.UIElements.TabItem,0.1,{ImageTransparency=1}):Play()

am(
aB.UIElements.TabItem.Frame.Title.TextLabel,
0.1,
{TextTransparency=0.4}
):Play()
if aB.UIElements.TabIcon then
am(aB.UIElements.TabIcon.ImageLabel,0.1,{ImageTransparency=0.2}):Play()
end
aB.Selected=false
end
ay.Selected=true
am(ay.UIElements.TabItem,0.1,{ImageTransparency=an}):Play()

am(ay.UIElements.TabItem.Frame.Title.TextLabel,0.1,{TextTransparency=0}):Play()
if ay.UIElements.TabIcon then
am(ay.UIElements.TabIcon.ImageLabel,0.1,{ImageTransparency=0}):Play()
end
ap.Value=ay.Original
end
Callback()
end)
elseif ar=="Menu"then
if not ay.Locked then
ak.AddSignal(ay.UIElements.TabItem.MouseEnter,function()
am(ay.UIElements.TabItem,0.08,{ImageTransparency=an}):Play()
end)
ak.AddSignal(ay.UIElements.TabItem.InputEnded,function()
am(ay.UIElements.TabItem,0.08,{ImageTransparency=1}):Play()
end)
end
ak.AddSignal(ay.UIElements.TabItem.MouseButton1Click,function()
if ap.Locked or ay.Locked then
return
end
Callback(ax.Callback or function()end)
end)
end

RecalculateCanvasSize()
RecalculateListSize()
else a.load'M'
:New{Parent=ap.UIElements.Menu.Frame.ScrollingFrame}
end
end

ap.UIElements.MenuCanvas.Size=UDim2.new(
0,
ap.MenuWidth+6+6+5+5+18+6+6,
ap.UIElements.MenuCanvas.Size.Y.Scale,
ap.UIElements.MenuCanvas.Size.Y.Offset
)
Callback()

ap.Values=av
end

as:Refresh(ap.Values)

function as.Select(au,av)
if av then
ap.Value=av
else
if ap.Multi then
ap.Value={}
else
ap.Value=nil
end
end
as:Refresh(ap.Values)
end

RecalculateListSize()
RecalculateCanvasSize()

function as.Open(au)
if not ap.Locked then
ap.UIElements.Menu.Visible=true
ap.UIElements.MenuCanvas.Visible=true
ap.UIElements.MenuCanvas.Active=true
ap.UIElements.Menu.Size=UDim2.new(1,0,0,0)
am(ap.UIElements.Menu,0.1,{
Size=UDim2.new(1,0,1,0),
ImageTransparency=0,
},Enum.EasingStyle.Quart,Enum.EasingDirection.Out):Play()

task.spawn(function()
task.wait(0.1)
if ap.Locked then
return
end
ap.Opened=true
end)

UpdatePosition()
end
end

function as.Close(au)
ap.Opened=false

am(ap.UIElements.Menu,0.25,{
Size=UDim2.new(1,0,0,0),
ImageTransparency=1,
},Enum.EasingStyle.Quart,Enum.EasingDirection.Out):Play()

task.spawn(function()
task.wait(0.1)
ap.UIElements.Menu.Visible=false
end)

task.spawn(function()
task.wait(0.25)
ap.UIElements.MenuCanvas.Visible=false
ap.UIElements.MenuCanvas.Active=false
end)
end

ak.AddSignal(
(
ap.UIElements.Dropdown and ap.UIElements.Dropdown.MouseButton1Click
or ap.DropdownFrame.UIElements.Main.MouseButton1Click
),
function()
as:Open()
end
)

ak.AddSignal(af.InputBegan,function(au)
if
au.UserInputType==Enum.UserInputType.MouseButton1
or au.UserInputType==Enum.UserInputType.Touch
then
local av=ap.UIElements.MenuCanvas
local aw,ax=av.AbsolutePosition,av.AbsoluteSize

local ay=ap.UIElements.Dropdown or ap.DropdownFrame.UIElements.Main
local az=ay.AbsolutePosition
local aA=ay.AbsoluteSize

local aB=ag.X>=az.X
and ag.X<=az.X+aA.X
and ag.Y>=az.Y
and ag.Y<=az.Y+aA.Y

local b=ag.X>=aw.X
and ag.X<=aw.X+ax.X
and ag.Y>=aw.Y
and ag.Y<=aw.Y+ax.Y

if ao.Window.CanDropdown and ap.Opened and not aB and not b then
as:Close()
end
end
end)

ak.AddSignal(
ap.UIElements.Dropdown and ap.UIElements.Dropdown:GetPropertyChangedSignal"AbsolutePosition"
or ap.DropdownFrame.UIElements.Main:GetPropertyChangedSignal"AbsolutePosition",
UpdatePosition
)

return as
end

return aa end function a.O()

local aa=(cloneref or clonereference or function(aa)
return aa
end)

aa(game:GetService"UserInputService")
aa(game:GetService"Players").LocalPlayer:GetMouse()local ae=
aa(game:GetService"Workspace").CurrentCamera

local af=a.load'd'
local ag=af.New local ah=
af.Tween

local ai=a.load'w'.New local aj=a.load'n'
.New
local ak=a.load'N'.New local al=

workspace.CurrentCamera

local am={
UICorner=10,
UIPadding=12,
MenuCorner=15,
MenuPadding=5,
TabPadding=10,
SearchBarHeight=39,
TabIcon=18,
}

function am.New(an,ao)
local ap={
__type="Dropdown",
Title=ao.Title or"Dropdown",
Desc=ao.Desc or nil,
Locked=ao.Locked or false,
LockedTitle=ao.LockedTitle,
Values=ao.Values or{},
MenuWidth=ao.MenuWidth or 180,
Value=ao.Value,
AllowNone=ao.AllowNone,
SearchBarEnabled=ao.SearchBarEnabled or false,
Multi=ao.Multi,
Callback=ao.Callback or nil,

UIElements={},

Opened=false,
Tabs={},

Width=150,
}

if ap.Multi and not ap.Value then
ap.Value={}
end
if ap.Values and typeof(ap.Value)=="number"then
ap.Value=ap.Values[ap.Value]
end

ap.DropdownFrame=a.load'C'{
Title=ap.Title,
Desc=ap.Desc,
Parent=ao.Parent,
TextOffset=ap.Callback and ap.Width or 20,
Hover=not ap.Callback and true or false,
Tab=ao.Tab,
Index=ao.Index,
Window=ao.Window,
ElementTable=ap,
ParentConfig=ao,
Tags=ao.Tags,
}

if ap.Callback then
ap.UIElements.Dropdown=
ai("",nil,ap.DropdownFrame.UIElements.Main,nil,ao.Window.NewElements and 12 or 10)

ap.UIElements.Dropdown.Frame.Frame.TextLabel.TextTruncate="AtEnd"
ap.UIElements.Dropdown.Frame.Frame.TextLabel.Size=
UDim2.new(1,ap.UIElements.Dropdown.Frame.Frame.TextLabel.Size.X.Offset-18-12-12,0,0)

ap.UIElements.Dropdown.Size=UDim2.new(0,ap.Width,0,36)
ap.UIElements.Dropdown.Position=UDim2.new(1,0,ao.Window.NewElements and 0 or 0.5,0)
ap.UIElements.Dropdown.AnchorPoint=Vector2.new(1,ao.Window.NewElements and 0 or 0.5)

end

ap.DropdownMenu=ak(ao,ap,am,"Dropdown")

ap.Display=ap.DropdownMenu.Display
ap.Refresh=ap.DropdownMenu.Refresh
ap.Select=ap.DropdownMenu.Select
ap.Open=ap.DropdownMenu.Open
ap.Close=ap.DropdownMenu.Close

ag("ImageLabel",{
Image=af.Icon"chevrons-up-down"[1],
ImageRectOffset=af.Icon"chevrons-up-down"[2].ImageRectPosition,
ImageRectSize=af.Icon"chevrons-up-down"[2].ImageRectSize,
Size=UDim2.new(0,18,0,18),
Position=UDim2.new(1,ap.UIElements.Dropdown and-12 or 0,0.5,0),
ThemeTag={
ImageColor3="Icon",
},
AnchorPoint=Vector2.new(1,0.5),
Parent=ap.UIElements.Dropdown and ap.UIElements.Dropdown.Frame
or ap.DropdownFrame.UIElements.Main,
})

function ap.Lock(aq)
ap.Locked=true
if ap.Opened or ap.UIElements.MenuCanvas.Visible then
ap:Close()
end
return ap.DropdownFrame:Lock(ap.LockedTitle)
end
function ap.Unlock(aq)
ap.Locked=false
return ap.DropdownFrame:Unlock()
end

if ap.Locked then
ap:Lock()
end

return ap.__type,ap
end

return am end function a.T()

local aa=a.load'd'
local af=aa.New
local ai=aa.Tween

local ak={}

function ak.New(al,am)
local an={
__type="Section",
Title=am.Title or"Section",
Desc=am.Desc,
Icon=am.Icon,
IconThemed=am.IconThemed,
TextXAlignment=am.TextXAlignment or"Left",
TextSize=am.TextSize or 19,
DescTextSize=am.DescTextSize or 16,
Box=am.Box or false,
BoxBorder=am.BoxBorder or false,
FontWeight=am.FontWeight or Enum.FontWeight.SemiBold,
DescFontWeight=am.DescFontWeight or Enum.FontWeight.Medium,
TextTransparency=am.TextTransparency or 0.05,
DescTextTransparency=am.DescTextTransparency or 0.4,
Opened=am.Opened or false,
UIElements={},

HeaderSize=48,
IconSize=20,
Padding=10,

Elements={},

Expandable=false,
}

local ao

function an.SetIcon(ap,aq)
an.Icon=aq or nil
if ao then
ao:Destroy()
end
if aq then
ao=aa.Image(
aq,
aq..":"..an.Title,
0,
am.Window.Folder,
an.__type,
true,
an.IconThemed,
"SectionIcon"
)
ao.Size=UDim2.new(0,an.IconSize,0,an.IconSize)
end
end

local ap=af("Frame",{
Size=UDim2.new(0,an.IconSize,0,an.IconSize),
BackgroundTransparency=1,
Visible=false,
},{
af("ImageLabel",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
Image=aa.Icon"chevron-down"[1],
ImageRectSize=aa.Icon"chevron-down"[2].ImageRectSize,
ImageRectOffset=aa.Icon"chevron-down"[2].ImageRectPosition,
ThemeTag={
ImageTransparency="SectionExpandIconTransparency",
ImageColor3="SectionExpandIcon",
},
}),
})

if an.Icon then
an:SetIcon(an.Icon)
end

local aq=af("Frame",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
},{
af("UIListLayout",{
FillDirection="Vertical",
HorizontalAlignment=an.TextXAlignment,
VerticalAlignment="Center",
Padding=UDim.new(0,4),
}),
})

local ar,as

local function createTitle(at,au)
return af("TextLabel",{
BackgroundTransparency=1,
TextXAlignment=an.TextXAlignment,
AutomaticSize="Y",
TextSize=au=="Title"and an.TextSize or an.DescTextSize,
TextTransparency=au=="Title"and an.TextTransparency or an.DescTextTransparency,
ThemeTag={
TextColor3="Text",
},
FontFace=Font.new(aa.Font,au=="Title"and an.FontWeight or an.DescFontWeight),

Text=at,
Size=UDim2.new(1,0,0,0),
TextWrapped=true,
Parent=aq,
})
end

ar=createTitle(an.Title,"Title")
if an.Desc then
as=createTitle(an.Desc,"Desc")
end

local function UpdateTitleSize()
local at=0
if ao then
at=at-(an.IconSize+8)
end
if ap.Visible then
at=at-(an.IconSize+8)
end
aq.Size=UDim2.new(1,at,0,0)
end

local at=aa.NewRoundFrame(am.Window.ElementConfig.UICorner,"Squircle",{
Size=UDim2.new(1,0,0,0),
BackgroundTransparency=1,
Parent=am.Parent,

AutomaticSize="Y",
ThemeTag={
ImageTransparency=an.Box and"SectionBoxBackgroundTransparency"or nil,
ImageColor3="SectionBoxBackground",
},
ImageTransparency=not an.Box and 1 or nil,
},{
aa.NewRoundFrame(am.Window.ElementConfig.UICorner-1,"SquircleOutline",{
Size=UDim2.new(1,0,1,0),

ThemeTag={

ImageColor3="SectionBoxBorder",
},
ImageTransparency=an.Box and an.BoxBorder and 0.92 or 1,
Name="Outline",
ClipsDescendants=true,
},{
af("TextButton",{
Size=UDim2.new(1,0,0,an.Expandable and 0 or(not as and an.HeaderSize or 0)),
BackgroundTransparency=1,
AutomaticSize=(not an.Expandable or as)and"Y"or nil,
Text="",
Name="Top",
},{
an.Box and af("UIPadding",{
PaddingTop=UDim.new(
0,
am.Window.ElementConfig.UIPadding+(am.Window.NewElements and 4 or 0)
),
PaddingLeft=UDim.new(
0,
am.Window.ElementConfig.UIPadding+(am.Window.NewElements and 4 or 0)
),
PaddingRight=UDim.new(
0,
am.Window.ElementConfig.UIPadding+(am.Window.NewElements and 4 or 0)
),
PaddingBottom=UDim.new(
0,
am.Window.ElementConfig.UIPadding+(am.Window.NewElements and 4 or 0)
),
})or nil,
ao,
aq,
af("UIListLayout",{
Padding=UDim.new(0,8),
FillDirection="Horizontal",
VerticalAlignment="Center",
HorizontalAlignment="Left",
}),
ap,
}),
af("Frame",{
BackgroundTransparency=1,
Size=UDim2.new(1,0,0,0),
AutomaticSize="Y",
Name="Content",
Visible=false,
Position=UDim2.new(0,0,0,an.HeaderSize+10),
},{
an.Box and af("UIPadding",{
PaddingLeft=UDim.new(0,am.Window.ElementConfig.UIPadding/1.5),
PaddingRight=UDim.new(0,am.Window.ElementConfig.UIPadding/1.5),
PaddingBottom=UDim.new(0,am.Window.ElementConfig.UIPadding/1.5),
})or nil,
af("UIListLayout",{
FillDirection="Vertical",
Padding=UDim.new(0,am.Tab.Gap),
VerticalAlignment="Top",
}),
}),
}),
})

an.ElementFrame=at

at.Outline.Top:GetPropertyChangedSignal"AbsoluteSize":Connect(function()
at.Outline.Content.Position=UDim2.new(0,0,0,(at.Outline.Top.AbsoluteSize.Y/am.UIScale)+10)

if an.Opened then
an:Open(true)
else
an.Close(true)
end
end)

local au=am.ElementsModule

au.Load(an,at.Outline.Content,au.Elements,am.Window,am.WindUI,function()
if not an.Expandable then
an.Expandable=true
ap.Visible=true
UpdateTitleSize()
end
end,au,am.UIScale,am.Tab)

UpdateTitleSize()

function an.SetTitle(av,aw)
an.Title=aw
ar.Text=aw
end

function an.SetDesc(av,aw)
an.Desc=aw
if not as then
as=createTitle(aw,"Desc")
end
as.Text=aw
end

function an.Destroy(av)
for aw,ax in next,an.Elements do
ax:Destroy()
end

at:Destroy()
end

function an.Open(av,aw)
if an.Expandable then
an.Opened=true
if aw then
at.Size=UDim2.new(
at.Size.X.Scale,
at.Size.X.Offset,
0,
at.Outline.Top.AbsoluteSize.Y/am.UIScale
+(at.Outline.Content.AbsoluteSize.Y/am.UIScale)
+10
)
ap.ImageLabel.Rotation=180
else
ai(at,0.33,{
Size=UDim2.new(
at.Size.X.Scale,
at.Size.X.Offset,
0,
at.Outline.Top.AbsoluteSize.Y/am.UIScale
+(at.Outline.Content.AbsoluteSize.Y/am.UIScale)
+10
),
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()

ai(
ap.ImageLabel,
0.2,
{Rotation=180},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
end
end
end
function an.Close(av,aw)
if an.Expandable then
an.Opened=false
if aw then
at.Size=UDim2.new(
at.Size.X.Scale,
at.Size.X.Offset,
0,
(at.Outline.Top.AbsoluteSize.Y/am.UIScale)
)
ap.ImageLabel.Rotation=0
else
ai(at,0.26,{
Size=UDim2.new(
at.Size.X.Scale,
at.Size.X.Offset,
0,
(at.Outline.Top.AbsoluteSize.Y/am.UIScale)
),
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
ai(
ap.ImageLabel,
0.2,
{Rotation=0},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
end
end
end

aa.AddSignal(at.Outline.Top.MouseButton1Click,function()
if an.Expandable then
if an.Opened then
an:Close()
else
an:Open()
end
end
end)

aa.AddSignal(at.Outline.Content.UIListLayout:GetPropertyChangedSignal"AbsoluteContentSize",function()
if an.Opened then
an:Open(true)
else
an:Close(true)
end
end)

task.defer(function()
if an.Expandable then

at.Size=
UDim2.new(at.Size.X.Scale,at.Size.X.Offset,0,at.Outline.Top.AbsoluteSize.Y/am.UIScale)
at.AutomaticSize="None"
at.Outline.Top.Size=UDim2.new(1,0,0,(not as and an.HeaderSize or 0))
at.Outline.Top.AutomaticSize=(not an.Expandable or as)and"Y"or"None"
at.Outline.Content.Visible=true
end
if an.Opened then
an:Open()
else
an:Close(true)
end
end)

return an.__type,an
end

return ak end function a._()

return{
Elements={
Paragraph=a.load'D',
Button=a.load'E',
Toggle=a.load'H',
Slider=a.load'I',

Dropdown=a.load'O',

Section=a.load'T',
Divider=a.load'M',

},
Load=function(aa,af,ai,ak,al,am,an,ao,ap)
for aq,ar in next,ai do
aa[aq]=function(as,at)
at=at or{}
at.Tab=ap or aa
at.ParentType=aa.__type
at.ParentTable=aa
at.Index=#aa.Elements+1
at.GlobalIndex=#ak.AllElements+1
at.Parent=af
at.Window=ak
at.WindUI=al
at.UIScale=ao
at.ElementsModule=an local

au, av=ar:New(at)

if at.Flag and typeof(at.Flag)=="string"then
if ak.CurrentConfig then
ak.CurrentConfig:Register(at.Flag,av)

if ak.PendingConfigData and ak.PendingConfigData[at.Flag]then
local aw=ak.PendingConfigData[at.Flag]

local ax=ak.ConfigManager
if ax.Parser[aw.__type]then
task.defer(function()
local ay,az=pcall(function()
ax.Parser[aw.__type].Load(av,aw)
end)

if ay then
ak.PendingConfigData[at.Flag]=nil
else
warn(
"[ WindUI ] Failed to apply pending config for '"
..at.Flag
.."': "
..tostring(az)
)
end
end)
end
end
else
ak.PendingFlags=ak.PendingFlags or{}
ak.PendingFlags[at.Flag]=av
end
end

local aw
for ax,ay in next,av do
if typeof(ay)=="table"and ax~="ElementFrame"and ax:match"Frame$"then
aw=ay
break
end
end

if aw then
av.ElementFrame=aw.UIElements.Main
function av.SetTitle(ax,ay)
return aw.SetTitle and aw:SetTitle(ay)
end
function av.SetDesc(ax,ay)
return aw.SetDesc and aw:SetDesc(ay)
end
function av.SetImage(ax,ay,az)
return aw.SetImage and aw:SetImage(ay,az)
end
function av.SetThumbnail(ax,ay,az)
return aw.SetThumbnail and aw:SetThumbnail(ay,az)
end
function av.Highlight(ax)
aw:Highlight()
end
function av.Destroy(ax)
aw:Destroy()

table.remove(ak.AllElements,at.GlobalIndex)
table.remove(aa.Elements,at.Index)
table.remove(ap.Elements,at.Index)
aa:UpdateAllElementShapes(aa)
end
end

ak.AllElements[at.Index]=av
aa.Elements[at.Index]=av
if ap then
ap.Elements[at.Index]=av
end

if ak.NewElements then
aa:UpdateAllElementShapes(aa)
end

if am then
am(av,aa.Elements)
end
return av
end
end
function aa.UpdateAllElementShapes(aq,ar)
for as,at in next,ar.Elements do
local au
for av,aw in pairs(at)do
if typeof(aw)=="table"and av:match"Frame$"then
au=aw
break
end
end

if not au and at.UpdateShape then
au=at
end

if au then

au.Index=as
if au.UpdateShape then

au.UpdateShape(ar)
end
end
end
end
end,
}end function a.aa()

local aa=(cloneref or clonereference or function(aa)
return aa
end)

local af=game:GetService"Players"

aa(game:GetService"UserInputService")
local ai=af.LocalPlayer:GetMouse()

local ak=a.load'd'
local al=ak.New

local am=a.load'B'.New
local an=a.load'x'.New

local ao={

Tabs={},
Containers={},
SelectedTab=nil,
TabCount=0,
ToolTipParent=nil,
TabHighlight=nil,

OnChangeFunc=function(ao)end,
}

function ao.Init(ap,aq,ar,as)
Window=ap
WindUI=aq
ao.ToolTipParent=ar
ao.TabHighlight=as
return ao
end

function ao.New(ap,aq)
local ar={
__type="Tab",
Title=ap.Title or"Tab",
Desc=ap.Desc,
Icon=ap.Icon,
IconColor=ap.IconColor,
IconShape=ap.IconShape,
IconThemed=ap.IconThemed,
Locked=ap.Locked,
ShowTabTitle=ap.ShowTabTitle,
TabTitleAlign=ap.TabTitleAlign or"Left",
CustomEmptyPage=(ap.CustomEmptyPage and next(ap.CustomEmptyPage)~=nil)and ap.CustomEmptyPage
or{Icon="lucide:frown",IconSize=48,Title="This tab is Empty",Desc=nil},
Border=ap.Border,
Selected=false,
Index=nil,
Parent=ap.Parent,
UIElements={},
Elements={},
ContainerFrame=nil,
UICorner=Window.UICorner-(Window.UIPadding/2),

Gap=Window.NewElements and 1 or 6,

TabPaddingX=4+(Window.UIPadding/2),
TabPaddingY=3+(Window.UIPadding/2),
TitlePaddingY=0,
}

if ar.IconShape then
ar.TabPaddingX=2+(Window.UIPadding/4)
ar.TabPaddingY=2+(Window.UIPadding/4)
ar.TitlePaddingY=2+(Window.UIPadding/4)
end

ao.TabCount=ao.TabCount+1

local as=ao.TabCount
ar.Index=as

ar.UIElements.Main=ak.NewRoundFrame(ar.UICorner,"Squircle",{
BackgroundTransparency=1,
Size=UDim2.new(1,-7,0,0),
AutomaticSize="Y",
Parent=ap.Parent,
ThemeTag={
ImageColor3="TabBackground",
},
ImageTransparency=1,
},{
ak.NewRoundFrame(ar.UICorner-1,"Glass-1.4",{
Size=UDim2.new(1,1,1,1),
ThemeTag={
ImageColor3="TabBorder",
},
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
ImageTransparency=1,
Name="Outline",
},{

}),
ak.NewRoundFrame(ar.UICorner,"Squircle",{
Size=UDim2.new(1,0,0,0),
AutomaticSize="Y",
ThemeTag={
ImageColor3="Text",
},
ImageTransparency=1,
Name="Frame",
},{
al("UIListLayout",{
SortOrder="LayoutOrder",
Padding=UDim.new(0,2+(Window.UIPadding/2)),
FillDirection="Horizontal",
VerticalAlignment="Center",
}),
al("TextLabel",{
Text=ar.Title,
ThemeTag={
TextColor3="TabTitle",
},
TextTransparency=not ar.Locked and 0.4 or 0.7,
TextSize=15,
Size=UDim2.new(1,0,0,0),
FontFace=Font.new(ak.Font,Enum.FontWeight.Medium),
TextWrapped=true,
RichText=true,
AutomaticSize="Y",
LayoutOrder=2,
TextXAlignment="Left",
BackgroundTransparency=1,
},{
al("UIPadding",{
PaddingTop=UDim.new(0,ar.TitlePaddingY),

PaddingBottom=UDim.new(0,ar.TitlePaddingY),
}),
}),
al("UIPadding",{
PaddingTop=UDim.new(0,ar.TabPaddingY),
PaddingLeft=UDim.new(0,ar.TabPaddingX),
PaddingRight=UDim.new(0,ar.TabPaddingX),
PaddingBottom=UDim.new(0,ar.TabPaddingY),
}),
}),
},true)

local at=0
local au
local av

if ar.Icon then
au=ak.Image(
ar.Icon,
ar.Icon..":"..ar.Title,
0,
Window.Folder,
ar.__type,
ar.IconColor and false or true,
ar.IconThemed,
"TabIcon"
)
au.Size=UDim2.new(0,16,0,16)
if ar.IconColor then
au.ImageLabel.ImageColor3=ar.IconColor
end
if not ar.IconShape then
au.Parent=ar.UIElements.Main.Frame
ar.UIElements.Icon=au
au.ImageLabel.ImageTransparency=not ar.Locked and 0 or 0.7
at=-18-(Window.UIPadding/2)
ar.UIElements.Main.Frame.TextLabel.Size=UDim2.new(1,at,0,0)
elseif ar.IconColor then
ak.NewRoundFrame(
ar.IconShape~="Circle"and(ar.UICorner+5-(2+(Window.UIPadding/4)))or 9999,
"Squircle",
{
Size=UDim2.new(0,26,0,26),
ImageColor3=ar.IconColor,
Parent=ar.UIElements.Main.Frame,
},
{
au,
ak.NewRoundFrame(
ar.IconShape~="Circle"and(ar.UICorner+5-(2+(Window.UIPadding/4)))or 9999,
"Glass-1.4",
{
Size=UDim2.new(1,0,1,0),
ThemeTag={
ImageColor3="White",
},
ImageTransparency=0,
Name="Outline",
},
{

}
),
}
)
au.AnchorPoint=Vector2.new(0.5,0.5)
au.Position=UDim2.new(0.5,0,0.5,0)
au.ImageLabel.ImageTransparency=0
au.ImageLabel.ImageColor3=ak.GetTextColorForHSB(ar.IconColor,0.68)
at=-28-(Window.UIPadding/2)
ar.UIElements.Main.Frame.TextLabel.Size=UDim2.new(1,at,0,0)
end

av=
ak.Image(ar.Icon,ar.Icon..":"..ar.Title,0,Window.Folder,ar.__type,true,ar.IconThemed)
av.Size=UDim2.new(0,16,0,16)
av.ImageLabel.ImageTransparency=not ar.Locked and 0 or 0.7
at=-30

end

ar.UIElements.ContainerFrame=al("ScrollingFrame",{
Size=UDim2.new(1,0,1,ar.ShowTabTitle and-((Window.UIPadding*2.4)+12)or 0),
BackgroundTransparency=1,
ScrollBarThickness=0,
ElasticBehavior="Never",
CanvasSize=UDim2.new(0,0,0,0),
AnchorPoint=Vector2.new(0,1),
Position=UDim2.new(0,0,1,0),
AutomaticCanvasSize="Y",

ScrollingDirection="Y",
},{
al("UIPadding",{
PaddingTop=UDim.new(0,not Window.HidePanelBackground and 20 or 10),
PaddingLeft=UDim.new(0,not Window.HidePanelBackground and 20 or 10),
PaddingRight=UDim.new(0,not Window.HidePanelBackground and 20 or 10),
PaddingBottom=UDim.new(0,not Window.HidePanelBackground and 20 or 10),
}),
al("UIListLayout",{
SortOrder="LayoutOrder",
Padding=UDim.new(0,ar.Gap),
HorizontalAlignment="Center",
}),
})

ar.UIElements.ContainerFrameCanvas=al("Frame",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
Visible=false,
Parent=Window.UIElements.MainBar,
ZIndex=5,
},{
ar.UIElements.ContainerFrame,
al("Frame",{
Size=UDim2.new(1,-14,1,-14),
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
BackgroundTransparency=1,
Name="ScrollSliderHolder",
}),
al("Frame",{
Size=UDim2.new(1,0,0,((Window.UIPadding*2.4)+12)),
BackgroundTransparency=1,
Visible=ar.ShowTabTitle or false,
Name="TabTitle",
},{
av,
al("TextLabel",{
Text=ar.Title,
ThemeTag={
TextColor3="Text",
},
TextSize=20,
TextTransparency=0.1,
Size=UDim2.new(0,0,1,0),
FontFace=Font.new(ak.Font,Enum.FontWeight.SemiBold),

RichText=true,
LayoutOrder=2,
TextXAlignment="Left",
BackgroundTransparency=1,
AutomaticSize="X",
}),
al("UIPadding",{
PaddingTop=UDim.new(0,20),
PaddingLeft=UDim.new(0,20),
PaddingRight=UDim.new(0,20),
PaddingBottom=UDim.new(0,20),
}),
al("UIListLayout",{
SortOrder="LayoutOrder",
Padding=UDim.new(0,10),
FillDirection="Horizontal",
VerticalAlignment="Center",
HorizontalAlignment=ar.TabTitleAlign,
}),
}),
al("Frame",{
Size=UDim2.new(1,0,0,1),
BackgroundTransparency=0.9,
ThemeTag={
BackgroundColor3="Text",
},
Position=UDim2.new(0,0,0,((Window.UIPadding*2.4)+12)),
Visible=ar.ShowTabTitle or false,
}),
})

ao.Containers[as]=ar.UIElements.ContainerFrameCanvas
ao.Tabs[as]=ar

ar.ContainerFrame=ar.UIElements.ContainerFrameCanvas

ak.AddSignal(ar.UIElements.Main.MouseButton1Click,function()
if not ar.Locked then
ao:SelectTab(as)
end
end)

if Window.ScrollBarEnabled then
an(
ar.UIElements.ContainerFrame,
ar.UIElements.ContainerFrameCanvas.ScrollSliderHolder,
Window,
4,
WindUI
)
end

local aw
local ax
local ay
local az=false

if ar.Desc then
ak.AddSignal(ar.UIElements.Main.InputBegan,function()
az=true
ax=task.spawn(function()
task.wait(0.35)
if az and not aw then
aw=am(ar.Desc,ao.ToolTipParent,true)
aw.Container.AnchorPoint=Vector2.new(0.5,0.5)

local function updatePosition()
if aw then
aw.Container.Position=UDim2.new(0,ai.X,0,ai.Y-4)
end
end

updatePosition()
ay=ai.Move:Connect(updatePosition)
aw:Open()
end
end)
end)
end

ak.AddSignal(ar.UIElements.Main.MouseEnter,function()
if not ar.Locked then
ak.SetThemeTag(ar.UIElements.Main.Frame,{
ImageTransparency="TabBackgroundHoverTransparency",
ImageColor3="TabBackgroundHover",
},0.1)
end
end)
ak.AddSignal(ar.UIElements.Main.InputEnded,function()
if ar.Desc then
az=false
if ax then
task.cancel(ax)
ax=nil
end
if ay then
ay:Disconnect()
ay=nil
end
if aw then
aw:Close()
aw=nil
end
end

if not ar.Locked then
ak.SetThemeTag(ar.UIElements.Main.Frame,{
ImageTransparency="TabBorderTransparency",
},0.1)
end
end)

function ar.ScrollToTheElement(aA,aB)
ar.UIElements.ContainerFrame.ScrollingEnabled=false

ak.Tween(ar.UIElements.ContainerFrame,0.45,{
CanvasPosition=Vector2.new(
0,
ar.Elements[aB].ElementFrame.AbsolutePosition.Y
-ar.UIElements.ContainerFrame.AbsolutePosition.Y
-ar.UIElements.ContainerFrame.UIPadding.PaddingTop.Offset
),
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()

task.spawn(function()
task.wait(0.48)

if ar.Elements[aB].Highlight then
ar.Elements[aB]:Highlight()
end
ar.UIElements.ContainerFrame.ScrollingEnabled=true
end)

return ar
end

local aA=a.load'_'

aA.Load(
ar,
ar.UIElements.ContainerFrame,
aA.Elements,
Window,
WindUI,
nil,
aA,
aq,
ar
)

function ar.LockAll(aB)

for b,d in next,Window.AllElements do
if d.Tab and d.Tab.Index and d.Tab.Index==ar.Index and d.Lock then
d:Lock()
end
end
end
function ar.UnlockAll(aB)
for b,d in next,Window.AllElements do
if d.Tab and d.Tab.Index and d.Tab.Index==ar.Index and d.Unlock then
d:Unlock()
end
end
end
function ar.GetLocked(aB)
local b={}

for d,f in next,Window.AllElements do
if f.Tab and f.Tab.Index and f.Tab.Index==ar.Index and f.Locked==true then
table.insert(b,f)
end
end

return b
end
function ar.GetUnlocked(aB)
local b={}

for d,f in next,Window.AllElements do
if f.Tab and f.Tab.Index and f.Tab.Index==ar.Index and f.Locked==false then
table.insert(b,f)
end
end

return b
end

function ar.Select(aB)
return ao:SelectTab(ar.Index)
end

task.spawn(function()
local aB
if ar.CustomEmptyPage.Icon then
aB=
ak.Image(ar.CustomEmptyPage.Icon,ar.CustomEmptyPage.Icon,0,"Temp","EmptyPage",true)
aB.Size=
UDim2.fromOffset(ar.CustomEmptyPage.IconSize or 48,ar.CustomEmptyPage.IconSize or 48)
end

local b=al("Frame",{
BackgroundTransparency=1,
Size=UDim2.new(1,0,1,-Window.UIElements.Main.Main.Topbar.AbsoluteSize.Y),
Parent=ar.UIElements.ContainerFrame,
},{
al("UIListLayout",{
Padding=UDim.new(0,8),
SortOrder="LayoutOrder",
VerticalAlignment="Center",
HorizontalAlignment="Center",
FillDirection="Vertical",
}),

aB,
ar.CustomEmptyPage.Title and al("TextLabel",{
AutomaticSize="XY",
Text=ar.CustomEmptyPage.Title,
ThemeTag={
TextColor3="Text",
},
TextSize=18,
TextTransparency=0.5,
BackgroundTransparency=1,
FontFace=Font.new(ak.Font,Enum.FontWeight.Medium),
})or nil,
ar.CustomEmptyPage.Desc and al("TextLabel",{
AutomaticSize="XY",
Text=ar.CustomEmptyPage.Desc,
ThemeTag={
TextColor3="Text",
},
TextSize=15,
TextTransparency=0.65,
BackgroundTransparency=1,
FontFace=Font.new(ak.Font,Enum.FontWeight.Regular),
})or nil,
})

local d
d=ak.AddSignal(ar.UIElements.ContainerFrame.ChildAdded,function()
b.Visible=false
d:Disconnect()
end)
end)

return ar
end

function ao.OnChange(ap,aq)
ao.OnChangeFunc=aq
end

function ao.SelectTab(ap,aq)
if not ao.Tabs[aq].Locked then
ao.SelectedTab=aq

for ar,as in next,ao.Tabs do
if not as.Locked then
ak.SetThemeTag(as.UIElements.Main,{
ImageTransparency="TabBorderTransparency",
},0.15)
if as.Border then
ak.SetThemeTag(as.UIElements.Main.Outline,{
ImageTransparency="TabBorderTransparency",
},0.15)
end
ak.SetThemeTag(as.UIElements.Main.Frame.TextLabel,{
TextTransparency="TabTextTransparency",
},0.15)
if as.UIElements.Icon and not as.IconColor then
ak.SetThemeTag(as.UIElements.Icon.ImageLabel,{
ImageTransparency="TabIconTransparency",
},0.15)
end
as.Selected=false
end
end
ak.SetThemeTag(ao.Tabs[aq].UIElements.Main,{
ImageColor3="TabBackgroundActive",
ImageTransparency="TabBackgroundActiveTransparency",
},0.15)
if ao.Tabs[aq].Border then
ak.SetThemeTag(ao.Tabs[aq].UIElements.Main.Outline,{
ImageTransparency="TabBorderTransparencyActive",
},0.15)
end
ak.SetThemeTag(ao.Tabs[aq].UIElements.Main.Frame.TextLabel,{
TextTransparency="TabTextTransparencyActive",
},0.15)
if ao.Tabs[aq].UIElements.Icon and not ao.Tabs[aq].IconColor then
ak.SetThemeTag(ao.Tabs[aq].UIElements.Icon.ImageLabel,{
ImageTransparency="TabIconTransparencyActive",
},0.15)
end
ao.Tabs[aq].Selected=true

task.spawn(function()
for ar,as in next,ao.Containers do
as.AnchorPoint=Vector2.new(0,0.05)
as.Visible=false
end
ao.Containers[aq].Visible=true
local ar=game:GetService"TweenService"

local as=TweenInfo.new(0.15,Enum.EasingStyle.Quart,Enum.EasingDirection.Out)
local at=ar:Create(ao.Containers[aq],as,{
AnchorPoint=Vector2.new(0,0),
})
at:Play()
end)

ao.OnChangeFunc(aq)
end
end

return ao end function a.ab()

local aa={}

local af=a.load'd'
local ai=af.New
local ak=af.Tween

local al=a.load'aa'

function aa.New(am,an,ao,ap,aq)
local ar={
Title=am.Title or"Section",
Icon=am.Icon,
IconThemed=am.IconThemed,
Opened=am.Opened or false,

HeaderSize=42,
IconSize=18,

Expandable=false,
}

local as
if ar.Icon then
as=af.Image(
ar.Icon,
ar.Icon,
0,
ao,
"Section",
true,
ar.IconThemed,
"TabSectionIcon"
)

as.Size=UDim2.new(0,ar.IconSize,0,ar.IconSize)
as.ImageLabel.ImageTransparency=.25
end

local at=ai("Frame",{
Size=UDim2.new(0,ar.IconSize,0,ar.IconSize),
BackgroundTransparency=1,
Visible=false
},{
ai("ImageLabel",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
Image=af.Icon"chevron-down"[1],
ImageRectSize=af.Icon"chevron-down"[2].ImageRectSize,
ImageRectOffset=af.Icon"chevron-down"[2].ImageRectPosition,
ThemeTag={
ImageColor3="Icon",
},
ImageTransparency=.7,
})
})

local au=ai("Frame",{
Size=UDim2.new(1,0,0,ar.HeaderSize),
BackgroundTransparency=1,
Parent=an,
ClipsDescendants=true,
},{
ai("TextButton",{
Size=UDim2.new(1,0,0,ar.HeaderSize),
BackgroundTransparency=1,
Text="",
},{
as,
ai("TextLabel",{
Text=ar.Title,
TextXAlignment="Left",
Size=UDim2.new(
1,
as and(-ar.IconSize-10)*2
or(-ar.IconSize-10),

1,
0
),
ThemeTag={
TextColor3="Text",
},
FontFace=Font.new(af.Font,Enum.FontWeight.SemiBold),
TextSize=14,
BackgroundTransparency=1,
TextTransparency=.7,

TextWrapped=true
}),
ai("UIListLayout",{
FillDirection="Horizontal",
VerticalAlignment="Center",
Padding=UDim.new(0,10)
}),
at,
ai("UIPadding",{
PaddingLeft=UDim.new(0,11),
PaddingRight=UDim.new(0,11),
})
}),
ai("Frame",{
BackgroundTransparency=1,
Size=UDim2.new(1,0,0,0),
AutomaticSize="Y",
Name="Content",
Visible=true,
Position=UDim2.new(0,0,0,ar.HeaderSize)
},{
ai("UIListLayout",{
FillDirection="Vertical",
Padding=UDim.new(0,aq.Gap),
VerticalAlignment="Bottom",
}),
})
})

function ar.Tab(av,aw)
if not ar.Expandable then
ar.Expandable=true
at.Visible=true
end
aw.Parent=au.Content
return al.New(aw,ap)
end

function ar.Open(av)
if ar.Expandable then
ar.Opened=true
ak(au,0.33,{
Size=UDim2.new(1,0,0,ar.HeaderSize+(au.Content.AbsoluteSize.Y/ap))
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()

ak(at.ImageLabel,0.1,{Rotation=180},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end
end
function ar.Close(av)
if ar.Expandable then
ar.Opened=false
ak(au,0.26,{
Size=UDim2.new(1,0,0,ar.HeaderSize)
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
ak(at.ImageLabel,0.1,{Rotation=0},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end
end

af.AddSignal(au.TextButton.MouseButton1Click,function()
if ar.Expandable then
if ar.Opened then
ar:Close()
else
ar:Open()
end
end
end)

af.AddSignal(au.Content.UIListLayout:GetPropertyChangedSignal"AbsoluteContentSize",function()
if ar.Opened then
ar:Open()
end
end)

if ar.Opened then
task.spawn(function()
task.wait()
ar:Open()
end)
end

return ar
end

return aa end function a.ac()
return{
Tab="table-of-contents",
Paragraph="type",
Button="square-mouse-pointer",
Toggle="toggle-right",
Slider="sliders-horizontal",
Keybind="command",
Input="text-cursor-input",
Dropdown="chevrons-up-down",
Code="terminal",
Colorpicker="palette",
}end function a.ad()
local aa=(cloneref or clonereference or function(aa)
return aa
end)

aa(game:GetService"UserInputService")

local af={
Margin=8,
Padding=9,
}

local ai=a.load'd'
local ak=ai.New
local al=ai.Tween

function af.new(am,an,ao)
local ap={
IconSize=18,
Padding=14,
Radius=22,
Width=400,
MaxHeight=380,

Icons=a.load'ac',
}

local aq=ak("TextBox",{
Text="",
PlaceholderText="Search...",
ThemeTag={
PlaceholderColor3="Placeholder",
TextColor3="Text",
},
Size=UDim2.new(1,-((ap.IconSize*2)+(ap.Padding*2)),0,0),
AutomaticSize="Y",
ClipsDescendants=true,
ClearTextOnFocus=false,
BackgroundTransparency=1,
TextXAlignment="Left",
FontFace=Font.new(ai.Font,Enum.FontWeight.Regular),
TextSize=18,
})

local ar=ak("ImageLabel",{
Image=ai.Icon"x"[1],
ImageRectSize=ai.Icon"x"[2].ImageRectSize,
ImageRectOffset=ai.Icon"x"[2].ImageRectPosition,
BackgroundTransparency=1,
ThemeTag={
ImageColor3="Icon",
},
ImageTransparency=0.1,
Size=UDim2.new(0,ap.IconSize,0,ap.IconSize),
},{
ak("TextButton",{
Size=UDim2.new(1,8,1,8),
BackgroundTransparency=1,
Active=true,
ZIndex=999999999,
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
Text="",
}),
})

local as=ak("ScrollingFrame",{
Size=UDim2.new(1,0,0,0),
AutomaticCanvasSize="Y",
ScrollingDirection="Y",
ElasticBehavior="Never",
ScrollBarThickness=0,
CanvasSize=UDim2.new(0,0,0,0),
BackgroundTransparency=1,
Visible=false,
},{
ak("UIListLayout",{
Padding=UDim.new(0,0),
FillDirection="Vertical",
}),
ak("UIPadding",{
PaddingTop=UDim.new(0,ap.Padding),
PaddingLeft=UDim.new(0,ap.Padding),
PaddingRight=UDim.new(0,ap.Padding),
PaddingBottom=UDim.new(0,ap.Padding),
}),
})

local at=ai.NewRoundFrame(ap.Radius,"Squircle",{
Size=UDim2.new(1,0,1,0),
ThemeTag={
ImageColor3="WindowSearchBarBackground",
},
ImageTransparency=0,
},{
ai.NewRoundFrame(ap.Radius,"Squircle",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,

Visible=false,
ThemeTag={
ImageColor3="White",
},
ImageTransparency=1,
Name="Frame",
},{
ak("Frame",{
Size=UDim2.new(1,0,0,46),
BackgroundTransparency=1,
},{

ak("Frame",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
},{
ak("ImageLabel",{
Image=ai.Icon"search"[1],
ImageRectSize=ai.Icon"search"[2].ImageRectSize,
ImageRectOffset=ai.Icon"search"[2].ImageRectPosition,
BackgroundTransparency=1,
ThemeTag={
ImageColor3="Icon",
},
ImageTransparency=0.1,
Size=UDim2.new(0,ap.IconSize,0,ap.IconSize),
}),
aq,
ar,
ak("UIListLayout",{
Padding=UDim.new(0,ap.Padding),
FillDirection="Horizontal",
VerticalAlignment="Center",
}),
ak("UIPadding",{
PaddingLeft=UDim.new(0,ap.Padding),
PaddingRight=UDim.new(0,ap.Padding),
}),
}),
}),
ak("Frame",{
BackgroundTransparency=1,
AutomaticSize="Y",
Size=UDim2.new(1,0,0,0),
Name="Results",
},{
ak("Frame",{
Size=UDim2.new(1,0,0,1),
ThemeTag={
BackgroundColor3="Outline",
},
BackgroundTransparency=0.9,
Visible=false,
}),
as,
ak("UISizeConstraint",{
MaxSize=Vector2.new(ap.Width,ap.MaxHeight),
}),
}),
ak("UIListLayout",{
Padding=UDim.new(0,0),
FillDirection="Vertical",
}),
}),
})

local au=ak("Frame",{
Size=UDim2.new(0,ap.Width,0,0),
AutomaticSize="Y",
Parent=an,
BackgroundTransparency=1,
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
Visible=false,

ZIndex=99999999,
},{
ak("UIScale",{
Scale=0.9,
}),
at,

})

local function CreateSearchTab(av,aw,ax,ay,az,aA)
local aB=ak("TextButton",{
Size=UDim2.new(1,0,0,0),
AutomaticSize="Y",
BackgroundTransparency=1,
Parent=ay or nil,
},{
ai.NewRoundFrame(ap.Radius-11,"Squircle",{
Size=UDim2.new(1,0,0,0),
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),

ThemeTag={
ImageColor3="Text",
},
ImageTransparency=1,
Name="Main",
},{
ai.NewRoundFrame(ap.Radius-11,"Glass-1",{
Size=UDim2.new(1,0,1,0),
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
ThemeTag={
ImageColor3="White",
},
ImageTransparency=1,
Name="Outline",
},{

ak("UIPadding",{
PaddingTop=UDim.new(0,ap.Padding-2),
PaddingLeft=UDim.new(0,ap.Padding),
PaddingRight=UDim.new(0,ap.Padding),
PaddingBottom=UDim.new(0,ap.Padding-2),
}),
ak("ImageLabel",{
Image=ai.Icon(ax)[1],
ImageRectSize=ai.Icon(ax)[2].ImageRectSize,
ImageRectOffset=ai.Icon(ax)[2].ImageRectPosition,
BackgroundTransparency=1,
ThemeTag={
ImageColor3="Icon",
},
ImageTransparency=0.1,
Size=UDim2.new(0,ap.IconSize,0,ap.IconSize),
}),
ak("Frame",{
Size=UDim2.new(1,-ap.IconSize-ap.Padding,0,0),
BackgroundTransparency=1,
},{
ak("TextLabel",{
Text=av,
ThemeTag={
TextColor3="Text",
},
TextSize=17,
BackgroundTransparency=1,
TextXAlignment="Left",
FontFace=Font.new(ai.Font,Enum.FontWeight.Medium),
Size=UDim2.new(1,0,0,0),
TextTruncate="AtEnd",
AutomaticSize="Y",
Name="Title",
}),
ak("TextLabel",{
Text=aw or"",
Visible=aw and true or false,
ThemeTag={
TextColor3="Text",
},
TextSize=15,
TextTransparency=0.3,
BackgroundTransparency=1,
TextXAlignment="Left",
FontFace=Font.new(ai.Font,Enum.FontWeight.Medium),
Size=UDim2.new(1,0,0,0),
TextTruncate="AtEnd",
AutomaticSize="Y",
Name="Desc",
})or nil,
ak("UIListLayout",{
Padding=UDim.new(0,6),
FillDirection="Vertical",
}),
}),
ak("UIListLayout",{
Padding=UDim.new(0,ap.Padding),
FillDirection="Horizontal",
}),
}),
},true),
ak("Frame",{
Name="ParentContainer",
Size=UDim2.new(1,-ap.Padding,0,0),
AutomaticSize="Y",
BackgroundTransparency=1,
Visible=az,

},{
ai.NewRoundFrame(99,"Squircle",{
Size=UDim2.new(0,2,1,0),
BackgroundTransparency=1,
ThemeTag={
ImageColor3="Text",
},
ImageTransparency=0.9,
}),
ak("Frame",{
Size=UDim2.new(1,-ap.Padding-2,0,0),
Position=UDim2.new(0,ap.Padding+2,0,0),
BackgroundTransparency=1,
},{
ak("UIListLayout",{
Padding=UDim.new(0,0),
FillDirection="Vertical",
}),
}),
}),
ak("UIListLayout",{
Padding=UDim.new(0,0),
FillDirection="Vertical",
HorizontalAlignment="Right",
}),
})

aB.Main.Size=UDim2.new(
1,
0,
0,
aB.Main.Outline.Frame.Desc.Visible
and(((ap.Padding-2)*2)+aB.Main.Outline.Frame.Title.TextBounds.Y+6+aB.Main.Outline.Frame.Desc.TextBounds.Y)
or(((ap.Padding-2)*2)+aB.Main.Outline.Frame.Title.TextBounds.Y)
)

ai.AddSignal(aB.Main.MouseEnter,function()
al(aB.Main,0.04,{ImageTransparency=0.95}):Play()

end)
ai.AddSignal(aB.Main.InputEnded,function()
al(aB.Main,0.08,{ImageTransparency=1}):Play()

end)
ai.AddSignal(aB.Main.MouseButton1Click,function()
if aA then
aA()
end
end)

return aB
end

local function ContainsText(av,aw)
if not aw or aw==""then
return false
end

if not av or av==""then
return false
end

local ax=string.lower(av)
local ay=string.lower(aw)

return string.find(ax,ay,1,true)~=nil
end

local function Search(av)
if not av or av==""then
return{}
end

local aw={}
for ax,ay in next,am.Tabs do
local az=ContainsText(ay.Title or"",av)
local aA={}

for aB,b in next,ay.Elements do
if b.__type~="Section"then
local d=ContainsText(b.Title or"",av)
local f=ContainsText(b.Desc or"",av)

if d or f then
aA[aB]={
Title=b.Title,
Desc=b.Desc,
Original=b,
__type=b.__type,
Index=aB,
}
end
end
end

if az or next(aA)~=nil then
aw[ax]={
Tab=ay,
Title=ay.Title,
Icon=ay.Icon,
Elements=aA,
}
end
end
return aw
end

ai.AddSignal(as.UIListLayout:GetPropertyChangedSignal"AbsoluteContentSize",function()

al(as,0.06,{
Size=UDim2.new(
1,
0,
0,
math.clamp(
as.UIListLayout.AbsoluteContentSize.Y+(ap.Padding*2),
0,
ap.MaxHeight
)
),
},Enum.EasingStyle.Quint,Enum.EasingDirection.InOut):Play()

end)

function ap.Open(av)
task.spawn(function()
at.Frame.Visible=true
au.Visible=true
al(au.UIScale,0.12,{Scale=1},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end)
end

function ap.Close(av,aw)
task.spawn(function()
ao()
at.Frame.Visible=false
al(au.UIScale,0.12,{Scale=1},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()

task.wait(0.12)
au.Visible=false
if aw then
au:Destroy()
end
end)
end

ai.AddSignal(ar.TextButton.MouseButton1Click,function()
ap:Close(true)
end)

ap:Open()

function ap.Search(av,aw)
aw=aw or""

local ax=Search(aw)

as.Visible=true
at.Frame.Results.Frame.Visible=true
for ay,az in next,as:GetChildren()do
if az.ClassName~="UIListLayout"and az.ClassName~="UIPadding"then
az:Destroy()
end
end

if ax and next(ax)~=nil then
for ay,az in next,ax do
local aA=ap.Icons.Tab
local aB=CreateSearchTab(az.Title,nil,aA,as,true,function()
ap:Close()
am:SelectTab(ay)
end)
if az.Elements and next(az.Elements)~=nil then
for b,d in next,az.Elements do
local f=ap.Icons[d.__type]
CreateSearchTab(
d.Title,
d.Desc,
f,
aB:FindFirstChild"ParentContainer"and aB.ParentContainer.Frame
or nil,
false,
function()
ap:Close()
am:SelectTab(ay)
if az.Tab.ScrollToTheElement then

az.Tab:ScrollToTheElement(d.Index)
end

end
)

end
end
end
elseif aw~=""then
ak("TextLabel",{
Size=UDim2.new(1,0,0,70),
Text="No results found",
TextSize=16,
ThemeTag={
TextColor3="Text",
},
TextTransparency=0.2,
BackgroundTransparency=1,
FontFace=Font.new(ai.Font,Enum.FontWeight.Medium),
Parent=as,
Name="NotFound",
})
else
as.Visible=false
at.Frame.Results.Frame.Visible=false
end
end

ai.AddSignal(aq:GetPropertyChangedSignal"Text",function()
ap:Search(aq.Text)
end)

return ap
end

return af end function a.ae()

local aa=(cloneref or clonereference or function(aa)
return aa
end)

local af=aa(game:GetService"UserInputService")
local ai=aa(game:GetService"RunService")
local ak=aa(game:GetService"Players")

local al=workspace.CurrentCamera

local am=a.load't'

local an=a.load'd'
local ao=an.New
local ap=an.Tween

local aq=a.load'w'.New
local ar=a.load'm'.New
local as=a.load'x'.New
local at=a.load'y'

return function(av)
local aw={
Title=av.Title or"UI Library",
Author=av.Author,
Icon=av.Icon,
IconSize=av.IconSize or 22,
IconThemed=av.IconThemed,
IconRadius=av.IconRadius or 0,
Folder=av.Folder,
Resizable=av.Resizable~=false,
Background=av.Background,
BackgroundImageTransparency=av.BackgroundImageTransparency or 0,
ShadowTransparency=av.ShadowTransparency or 0.6,
User=av.User or{},
Footer=av.Footer or{},
Topbar=av.Topbar or{Height=52,ButtonsType="Default"},

Size=av.Size,

MinSize=av.MinSize or Vector2.new(560,350),
MaxSize=av.MaxSize or Vector2.new(850,560),

TopBarButtonIconSize=av.TopBarButtonIconSize,

ToggleKey=av.ToggleKey,
ElementsRadius=av.ElementsRadius,
Radius=av.Radius or 16,
Transparent=av.Transparent or false,
HideSearchBar=av.HideSearchBar~=false,
ScrollBarEnabled=av.ScrollBarEnabled or false,
SideBarWidth=av.SideBarWidth or 200,
Acrylic=av.Acrylic or false,
NewElements=av.NewElements or false,
IgnoreAlerts=av.IgnoreAlerts or false,
HidePanelBackground=av.HidePanelBackground or false,
AutoScale=av.AutoScale~=false,
OpenButton=av.OpenButton,
DragFrameSize=160,

Position=UDim2.new(0.5,0,0.5,0),
UICorner=16,
UIPadding=14,
UIElements={},
CanDropdown=true,
Closed=false,
Parent=av.Parent,
Destroyed=false,
IsFullscreen=false,
CanResize=av.Resizable~=false,
IsOpenButtonEnabled=true,

CurrentConfig=nil,
ConfigManager=nil,
AcrylicPaint=nil,
CurrentTab=nil,
TabModule=nil,

OnOpenCallback=nil,
OnCloseCallback=nil,
OnDestroyCallback=nil,

IsPC=false,

Gap=5,

TopBarButtons={},
AllElements={},

ElementConfig={},

PendingFlags={},

IsToggleDragging=false,
}

aw.UICorner=aw.Radius

aw.TopBarButtonIconSize=aw.TopBarButtonIconSize or(aw.Topbar.ButtonsType=="Mac"and 11 or 16)

aw.ElementConfig={
UIPadding=(aw.NewElements and 10 or 13),
UICorner=aw.ElementsRadius or(aw.NewElements and 23 or 16),
}

local ax=aw.Size or UDim2.new(0,580,0,460)
aw.Size=UDim2.new(
ax.X.Scale,
math.clamp(ax.X.Offset,aw.MinSize.X,aw.MaxSize.X),
ax.Y.Scale,
math.clamp(ax.Y.Offset,aw.MinSize.Y,aw.MaxSize.Y)
)

if aw.Topbar=={}then
aw.Topbar={Height=52,ButtonsType="Default"}
end

local ay=ao("UICorner",{
CornerRadius=UDim.new(0,aw.UICorner),
})

if aw.Acrylic then local
az=am.AcrylicPaint{UseAcrylic=aw.Acrylic}

aw.AcrylicPaint=az
end

local az=ao("Frame",{
Size=UDim2.new(0,32,0,32),
Position=UDim2.new(1,0,1,0),
AnchorPoint=Vector2.new(0.5,0.5),
BackgroundTransparency=1,
ZIndex=99,
Active=true,
},{
ao("ImageLabel",{
Size=UDim2.new(0,96,0,96),
BackgroundTransparency=1,
Image="rbxassetid://120997033468887",
Position=UDim2.new(0.5,-16,0.5,-16),
AnchorPoint=Vector2.new(0.5,0.5),
ImageTransparency=1,
}),
})
local aA=an.NewRoundFrame(aw.UICorner,"Squircle",{
Size=UDim2.new(1,0,1,0),
ImageTransparency=1,
ImageColor3=Color3.new(0,0,0),
ZIndex=98,
Active=false,
},{
ao("ImageLabel",{
Size=UDim2.new(0,70,0,70),
Image=an.Icon"expand"[1],
ImageRectOffset=an.Icon"expand"[2].ImageRectPosition,
ImageRectSize=an.Icon"expand"[2].ImageRectSize,
BackgroundTransparency=1,
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
ImageTransparency=1,
}),
})

local aB=an.NewRoundFrame(aw.UICorner,"Squircle",{
Size=UDim2.new(1,0,1,0),
ImageTransparency=1,
ImageColor3=Color3.new(0,0,0),
ZIndex=999,
Active=false,
})

aw.UIElements.SideBar=ao("ScrollingFrame",{
Size=UDim2.new(
1,
aw.ScrollBarEnabled and-3-(aw.UIPadding/2)or 0,
1,
not aw.HideSearchBar and-45 or 0
),
Position=UDim2.new(0,0,1,0),
AnchorPoint=Vector2.new(0,1),
BackgroundTransparency=1,
ScrollBarThickness=0,
ElasticBehavior="Never",
CanvasSize=UDim2.new(0,0,0,0),
AutomaticCanvasSize="Y",
ScrollingDirection="Y",
ClipsDescendants=true,
VerticalScrollBarPosition="Left",
},{
ao("Frame",{
BackgroundTransparency=1,
AutomaticSize="Y",
Size=UDim2.new(1,0,0,0),
Name="Frame",
},{
ao("UIPadding",{

PaddingBottom=UDim.new(0,aw.UIPadding/2),
}),
ao("UIListLayout",{
SortOrder="LayoutOrder",
Padding=UDim.new(0,aw.Gap),
}),
}),
ao("UIPadding",{

PaddingLeft=UDim.new(0,aw.UIPadding/2),
PaddingRight=UDim.new(0,aw.UIPadding/2),
PaddingBottom=UDim.new(0,aw.UIPadding/2),
}),

})

aw.UIElements.SideBarContainer=ao("Frame",{
Size=UDim2.new(
0,
aw.SideBarWidth,
1,
aw.User.Enabled and-aw.Topbar.Height-42-(aw.UIPadding*2)or-aw.Topbar.Height
),
Position=UDim2.new(0,0,0,aw.Topbar.Height),
BackgroundTransparency=1,
Visible=true,
},{
ao("Frame",{
Name="Content",
BackgroundTransparency=1,
Size=UDim2.new(1,0,1,not aw.HideSearchBar and-45-aw.UIPadding or-aw.UIPadding/2),
Position=UDim2.new(0,0,1,-aw.UIPadding/2),
AnchorPoint=Vector2.new(0,1),
}),
aw.UIElements.SideBar,
})

if aw.ScrollBarEnabled then
as(
aw.UIElements.SideBar,
aw.UIElements.SideBarContainer.Content,
aw,
3,
av.WindUI
)
end

aw.UIElements.MainBar=ao("Frame",{
Size=UDim2.new(1,-aw.UIElements.SideBarContainer.AbsoluteSize.X,1,-aw.Topbar.Height),
Position=UDim2.new(1,0,1,0),
AnchorPoint=Vector2.new(1,1),
BackgroundTransparency=1,
},{
an.NewRoundFrame(aw.UICorner-(aw.UIPadding/2),"Squircle",{
Size=UDim2.new(1,0,1,0),
ThemeTag={
ImageColor3="PanelBackground",
ImageTransparency="PanelBackgroundTransparency",
},

ZIndex=3,
Name="Background",
Visible=not aw.HidePanelBackground,
}),
ao("UIPadding",{

PaddingLeft=UDim.new(0,aw.UIPadding/2),
PaddingRight=UDim.new(0,aw.UIPadding/2),
PaddingBottom=UDim.new(0,aw.UIPadding/2),
}),
})

local b=ao("ImageLabel",{
Image="rbxassetid://8992230677",
ThemeTag={
ImageColor3="WindowShadow",

},
ImageTransparency=1,
Size=UDim2.new(1,100,1,100),
Position=UDim2.new(0,-50,0,-50),
ScaleType="Slice",
SliceCenter=Rect.new(99,99,99,99),
BackgroundTransparency=1,
ZIndex=-999999999999999,
Name="Blur",
})

if af.TouchEnabled and not af.KeyboardEnabled then
aw.IsPC=false
elseif af.KeyboardEnabled then
aw.IsPC=true
else
aw.IsPC=nil
end

local d
if aw.User then
local function GetUserThumb()
return "rbxthumb://type=AvatarHeadShot&id="..tostring(ak.LocalPlayer.UserId).."&w=420&h=420"
end

d=ao("TextButton",{
Size=UDim2.new(
0,
aw.UIElements.SideBarContainer.AbsoluteSize.X-(aw.UIPadding/2),
0,
42+aw.UIPadding
),
Position=UDim2.new(0,aw.UIPadding/2,1,-(aw.UIPadding/2)),
AnchorPoint=Vector2.new(0,1),
BackgroundTransparency=1,
Visible=aw.User.Enabled or false,
},{
an.NewRoundFrame(aw.UICorner-(aw.UIPadding/2),"SquircleOutline",{
Size=UDim2.new(1,0,1,0),
ThemeTag={
ImageColor3="Text",
},
ImageTransparency=1,
Name="Outline",
},{
ao("UIGradient",{
Rotation=78,
Color=ColorSequence.new{
ColorSequenceKeypoint.new(0.0,Color3.fromRGB(255,255,255)),
ColorSequenceKeypoint.new(0.5,Color3.fromRGB(255,255,255)),
ColorSequenceKeypoint.new(1.0,Color3.fromRGB(255,255,255)),
},
Transparency=NumberSequence.new{
NumberSequenceKeypoint.new(0.0,0.1),
NumberSequenceKeypoint.new(0.5,1),
NumberSequenceKeypoint.new(1.0,0.1),
},
}),
}),
an.NewRoundFrame(aw.UICorner-(aw.UIPadding/2),"Squircle",{
Size=UDim2.new(1,0,1,0),
ThemeTag={
ImageColor3="Text",
},
ImageTransparency=1,
Name="UserIcon",
},{
ao("ImageLabel",{
Image=GetUserThumb(),
BackgroundTransparency=1,
Size=UDim2.new(0,42,0,42),
ThemeTag={
BackgroundColor3="Text",
},
BackgroundTransparency=0.93,
},{
ao("UICorner",{
CornerRadius=UDim.new(1,0),
}),
}),
ao("Frame",{
AutomaticSize="XY",
BackgroundTransparency=1,
},{
ao("TextLabel",{
Text=aw.User.Anonymous and"Anonymous"or ak.LocalPlayer.DisplayName,
TextSize=17,
ThemeTag={
TextColor3="Text",
},
FontFace=Font.new(an.Font,Enum.FontWeight.SemiBold),
AutomaticSize="Y",
BackgroundTransparency=1,
Size=UDim2.new(1,-27,0,0),
TextTruncate="AtEnd",
TextXAlignment="Left",
Name="DisplayName",
}),
ao("TextLabel",{
Text=aw.User.Anonymous and"anonymous"or ak.LocalPlayer.Name,
TextSize=15,
TextTransparency=0.6,
ThemeTag={
TextColor3="Text",
},
FontFace=Font.new(an.Font,Enum.FontWeight.Medium),
AutomaticSize="Y",
BackgroundTransparency=1,
Size=UDim2.new(1,-27,0,0),
TextTruncate="AtEnd",
TextXAlignment="Left",
Name="UserName",
}),
ao("UIListLayout",{
Padding=UDim.new(0,4),
HorizontalAlignment="Left",
}),
}),
ao("UIListLayout",{
Padding=UDim.new(0,aw.UIPadding),
FillDirection="Horizontal",
VerticalAlignment="Center",
}),
ao("UIPadding",{
PaddingLeft=UDim.new(0,aw.UIPadding/2),
PaddingRight=UDim.new(0,aw.UIPadding/2),
}),
}),
})

function aw.User.Enable(f)
aw.User.Enabled=true
ap(
aw.UIElements.SideBarContainer,
0.25,
{Size=UDim2.new(0,aw.SideBarWidth,1,-aw.Topbar.Height-42-(aw.UIPadding*2))},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
d.Visible=true
end
function aw.User.Disable(f)
aw.User.Enabled=false
ap(
aw.UIElements.SideBarContainer,
0.25,
{Size=UDim2.new(0,aw.SideBarWidth,1,-aw.Topbar.Height)},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
d.Visible=false
end
function aw.User.SetAnonymous(f,g)
if g~=false then
g=true
end
aw.User.Anonymous=g
d.UserIcon.ImageLabel.Image=GetUserThumb()
d.UserIcon.Frame.DisplayName.Text=g and"Anonymous"or ak.LocalPlayer.DisplayName
d.UserIcon.Frame.UserName.Text=g and"anonymous"or ak.LocalPlayer.Name
end

if aw.User.Enabled then
aw.User:Enable()
else
aw.User:Disable()
end

if aw.User.Callback then
an.AddSignal(d.MouseButton1Click,function()
aw.User.Callback()
end)
an.AddSignal(d.MouseEnter,function()
ap(d.UserIcon,0.04,{ImageTransparency=0.95}):Play()
ap(d.Outline,0.04,{ImageTransparency=0.85}):Play()
end)
an.AddSignal(d.InputEnded,function()
ap(d.UserIcon,0.04,{ImageTransparency=1}):Play()
ap(d.Outline,0.04,{ImageTransparency=1}):Play()
end)
end
end

local f
local g

local h=false
local i

if aw.Background then
i=ao("ImageLabel",{
BackgroundTransparency=1,
Size=UDim2.new(1,0,1,0),
Image=typeof(aw.Background)=="string"and aw.Background or"",
ImageTransparency=1,
ScaleType="Crop",
},{
ao("UICorner",{
CornerRadius=UDim.new(0,aw.UICorner),
}),
})
end

local r=an.NewRoundFrame(99,"Squircle",{
ImageTransparency=0.8,
ImageColor3=Color3.new(1,1,1),
Size=UDim2.new(0,0,0,4),
Position=UDim2.new(0.5,0,1,4),
AnchorPoint=Vector2.new(0.5,0),
},{
ao("TextButton",{
Size=UDim2.new(1,12,1,12),
BackgroundTransparency=1,
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5),
Active=true,
ZIndex=99,
Name="Frame",
}),
})

function createAuthor(u)
return ao("TextLabel",{
Text=u,
FontFace=Font.new(an.Font,Enum.FontWeight.Medium),
BackgroundTransparency=1,
TextTransparency=0.35,
AutomaticSize="XY",
Parent=aw.UIElements.Main and aw.UIElements.Main.Main.Topbar.Left.Title,
TextXAlignment="Left",
TextSize=13,
LayoutOrder=2,
ThemeTag={
TextColor3="WindowTopbarAuthor",
},
Name="Author",
})
end

local u
local v

if aw.Author then
u=createAuthor(aw.Author)
end

local x=ao("TextLabel",{
Text=aw.Title,
FontFace=Font.new(an.Font,Enum.FontWeight.SemiBold),
BackgroundTransparency=1,
AutomaticSize="XY",
Name="Title",
TextXAlignment="Left",
TextSize=16,
ThemeTag={
TextColor3="WindowTopbarTitle",
},
})

aw.UIElements.Main=ao("Frame",{
Size=UDim2.new(aw.Size.X.Scale,aw.Size.X.Offset,0,0),
Position=aw.Position,
BackgroundTransparency=1,
Parent=av.Parent,
AnchorPoint=Vector2.new(0.5,0.5),
Active=true,

},{
av.WindUI.UIScaleObj,
aw.AcrylicPaint and aw.AcrylicPaint.Frame or nil,
b,
an.NewRoundFrame(aw.UICorner,"Squircle",{
ImageTransparency=1,
Size=UDim2.new(1,0,1,0),
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
Name="Background",
ThemeTag={
ImageColor3="WindowBackground",
},

},{
i,
r,
az,
}),

ay,
aA,
aB,
ao("Frame",{
Size=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
Name="Main",

Visible=false,
ZIndex=97,
},{
ao("UICorner",{
CornerRadius=UDim.new(0,aw.UICorner),
}),
aw.UIElements.SideBarContainer,
aw.UIElements.MainBar,

d,

g,
ao("Frame",{
Size=UDim2.new(1,0,0,aw.Topbar.Height),
BackgroundTransparency=1,
BackgroundColor3=Color3.fromRGB(50,50,50),
Name="Topbar",
},{
f,

ao("Frame",{
AutomaticSize="X",
Size=UDim2.new(0,0,1,0),
BackgroundTransparency=1,
Name="Left",
},{
ao("UIListLayout",{
Padding=UDim.new(0,aw.UIPadding+4),
SortOrder="LayoutOrder",
FillDirection="Horizontal",
VerticalAlignment="Center",
}),
ao("Frame",{
AutomaticSize="XY",
BackgroundTransparency=1,
Name="Title",
Size=UDim2.new(0,0,1,0),
LayoutOrder=2,
},{
ao("UIListLayout",{
Padding=UDim.new(0,0),
SortOrder="LayoutOrder",
FillDirection="Vertical",
VerticalAlignment="Center",
}),
x,
u,
}),
ao("UIPadding",{
PaddingLeft=UDim.new(0,4),
}),
}),
ao("CanvasGroup",{
Size=UDim2.new(0,0,1,0),
BackgroundTransparency=1,
Name="Center",
AnchorPoint=Vector2.new(0,0.5),
Position=UDim2.new(0,0,0.5,0),
AutomaticSize="Y",
Visible=false,
},{

ao("ScrollingFrame",{
Name="Holder",
BackgroundTransparency=1,
AutomaticSize="Y",
ScrollBarThickness=0,
ScrollingDirection="X",
AutomaticCanvasSize="X",
CanvasSize=UDim2.new(0,0,0,0),
Size=UDim2.new(1,0,1,0),

},{

ao("UIListLayout",{
FillDirection="Horizontal",
VerticalAlignment="Center",
HorizontalAlignment="Left",
Padding=UDim.new(0,aw.UIPadding/2),
}),
}),
}),
ao("Frame",{
AutomaticSize="XY",
BackgroundTransparency=1,
Position=UDim2.new(aw.Topbar.ButtonsType=="Default"and 1 or 0,0,0.5,0),
AnchorPoint=Vector2.new(aw.Topbar.ButtonsType=="Default"and 1 or 0,0.5),
Name="Right",
},{
ao("UIListLayout",{
Padding=UDim.new(0,aw.Topbar.ButtonsType=="Default"and 9 or 0),
FillDirection="Horizontal",
SortOrder="LayoutOrder",
}),
}),
ao("UIPadding",{
PaddingTop=UDim.new(0,aw.UIPadding),
PaddingLeft=UDim.new(
0,
aw.Topbar.ButtonsType=="Default"and aw.UIPadding or aw.UIPadding-2
),
PaddingRight=UDim.new(0,8),
PaddingBottom=UDim.new(0,aw.UIPadding),
}),
}),
}),
})

an.AddSignal(aw.UIElements.Main.Main.Topbar.Left:GetPropertyChangedSignal"AbsoluteSize",function()
local z=0
local A=aw.UIElements.Main.Main.Topbar.Right.UIListLayout.AbsoluteContentSize.X
/av.WindUI.UIScale

z=aw.UIElements.Main.Main.Topbar.Left.AbsoluteSize.X/av.WindUI.UIScale
if aw.Topbar.ButtonsType~="Default"then
z=z+A+aw.UIPadding-4
end

aw.UIElements.Main.Main.Topbar.Center.Position=
UDim2.new(0,z+(aw.UIPadding/av.WindUI.UIScale),0.5,0)
aw.UIElements.Main.Main.Topbar.Center.Size=UDim2.new(
1,
-z
-(aw.UIPadding/av.WindUI.UIScale)
-(aw.Topbar.ButtonsType=="Default"and A+aw.UIPadding or 0),
1,
0
)
end)

if aw.Topbar.ButtonsType~="Default"then
an.AddSignal(aw.UIElements.Main.Main.Topbar.Right:GetPropertyChangedSignal"AbsoluteSize",function()
aw.UIElements.Main.Main.Topbar.Left.Position=UDim2.new(
0,
(aw.UIElements.Main.Main.Topbar.Right.AbsoluteSize.X/av.WindUI.UIScale)+aw.UIPadding-4,
0,
0
)
end)
end

function aw.CreateTopbarButton(z,A,B,C,F,G,H,J)
local L=an.Image(
B,
B,
0,
aw.Folder,
"WindowTopbarIcon",
aw.Topbar.ButtonsType=="Default"and true or false,
G,
"WindowTopbarButtonIcon"
)
L.Size=aw.Topbar.ButtonsType=="Default"
and UDim2.new(0,J or aw.TopBarButtonIconSize,0,J or aw.TopBarButtonIconSize)
or UDim2.new(0,0,0,0)
L.AnchorPoint=Vector2.new(0.5,0.5)
L.Position=UDim2.new(0.5,0,0.5,0)
L.ImageLabel.ImageTransparency=aw.Topbar.ButtonsType=="Default"and 0 or 1

if aw.Topbar.ButtonsType~="Default"then
L.ImageLabel.ImageColor3=an.GetTextColorForHSB(H)
end

local M=an.NewRoundFrame(
aw.Topbar.ButtonsType=="Default"and aw.UICorner-(aw.UIPadding/2)or 999,
"Squircle",
{
Size=aw.Topbar.ButtonsType=="Default"
and UDim2.new(0,aw.Topbar.Height-16,0,aw.Topbar.Height-16)
or UDim2.new(0,14,0,14),
LayoutOrder=F or 999,

ZIndex=9999,
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
ImageColor3=aw.Topbar.ButtonsType~="Default"and(H or Color3.fromHex"#ff3030")or nil,
ThemeTag=aw.Topbar.ButtonsType=="Default"and{
ImageColor3="Text",
}or nil,
ImageTransparency=aw.Topbar.ButtonsType=="Default"and 1 or 0,
},
{

L,
ao("UIScale",{
Scale=1,
}),
},
true
)

local N=ao("Frame",{
Size=aw.Topbar.ButtonsType~="Default"and UDim2.new(0,24,0,24)
or UDim2.new(0,aw.Topbar.Height-16,0,aw.Topbar.Height-16),
BackgroundTransparency=1,
Parent=aw.UIElements.Main.Main.Topbar.Right,
LayoutOrder=F or 999,
},{
M,
})

aw.TopBarButtons[100-F]={
Name=A,
Object=N,
}

an.AddSignal(M.MouseButton1Click,function()
if C then
C()
end
end)
an.AddSignal(M.MouseEnter,function()
if aw.Topbar.ButtonsType=="Default"then
ap(M,0.15,{ImageTransparency=0.93}):Play()

else

ap(
L.ImageLabel,
0.1,
{ImageTransparency=0},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
ap(L,0.1,{
Size=UDim2.new(
0,
J or aw.TopBarButtonIconSize,
0,
J or aw.TopBarButtonIconSize
),
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end
end)

an.AddSignal(M.MouseButton1Down,function()
ap(M.UIScale,0.2,{Scale=0.9},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end)

an.AddSignal(M.MouseLeave,function()
if aw.Topbar.ButtonsType=="Default"then
ap(M,0.1,{ImageTransparency=1}):Play()

else

ap(
L.ImageLabel,
0.1,
{ImageTransparency=1},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
ap(
L,
0.1,
{Size=UDim2.new(0,0,0,0)},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
end
end)

an.AddSignal(M.InputEnded,function()
ap(M.UIScale,0.2,{Scale=1},Enum.EasingStyle.Quint,Enum.EasingDirection.InOut):Play()
end)

return M
end

function aw.Topbar.Button(z,A:{
Name:string,
Icon:string,
Callback:any,
LayoutOrder:number,
IconThemed:boolean,
Color:Color3,
IconSize:number,
})
return aw:CreateTopbarButton(
A.Name,
A.Icon,
A.Callback,
A.LayoutOrder or 0,
A.IconThemed,
A.Color,
A.IconSize
)
end

local z=an.Drag(
aw.UIElements.Main,
{aw.UIElements.Main.Main.Topbar,r.Frame},
function(z,A)
if not aw.Closed then
if z and A==r.Frame then
ap(r,0.1,{ImageTransparency=0.35}):Play()
else
ap(r,0.2,{ImageTransparency=0.8}):Play()
end
aw.Position=aw.UIElements.Main.Position
aw.Dragging=z
end
end
)

if not h and aw.Background and typeof(aw.Background)=="table"then
local A=ao"UIGradient"
for B,C in next,aw.Background do
A[B]=C
end

aw.UIElements.BackgroundGradient=an.NewRoundFrame(aw.UICorner,"Squircle",{
Size=UDim2.new(1,0,1,0),
Parent=aw.UIElements.Main.Background,
ImageTransparency=aw.Transparent and av.WindUI.TransparencyValue or 0,
},{
A,
})
end

aw.OpenButtonMain=a.load'A'.New(aw)

task.spawn(function()
if aw.Icon then
local A=ao("Frame",{
Size=UDim2.new(0,22,0,22),
BackgroundTransparency=1,
Parent=aw.UIElements.Main.Main.Topbar.Left,
})

v=an.Image(
aw.Icon,
aw.Title,
aw.IconRadius,
aw.Folder,
"Window",
true,
aw.IconThemed,
"WindowTopbarIcon"
)
v.Parent=A
v.Size=UDim2.new(0,aw.IconSize,0,aw.IconSize)
v.Position=UDim2.new(0.5,0,0.5,0)
v.AnchorPoint=Vector2.new(0.5,0.5)

aw.OpenButtonMain:SetIcon(aw.Icon)

else
aw.OpenButtonMain:SetIcon(aw.Icon)

end
end)

function aw.SetToggleKey(A,B)
aw.ToggleKey=B
end

function aw.SetTitle(A,B)
aw.Title=B
x.Text=B
end

function aw.SetAuthor(A,B)
aw.Author=B
if not u then
u=createAuthor(aw.Author)
end

u.Text=B
end

function aw.SetSize(A,B)
if typeof(B)=="UDim2"then
aw.Size=B

ap(aw.UIElements.Main,0.08,{Size=B},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end
end

function aw.SetBackgroundImage(A,B)
aw.UIElements.Main.Background.ImageLabel.Image=B
end
function aw.SetBackgroundImageTransparency(A,B)
if i and i:IsA"ImageLabel"then
i.ImageTransparency=math.floor(B*10+0.5)/10
end
aw.BackgroundImageTransparency=math.floor(B*10+0.5)/10
end

function aw.SetBackgroundTransparency(A,B)
local C=math.floor(tonumber(B)*10+0.5)/10
av.WindUI.TransparencyValue=C
aw:ToggleTransparency(C>0)
end

local A
local B
an.Icon"minimize"
an.Icon"maximize"

aw:CreateTopbarButton(
"Fullscreen",
aw.Topbar.ButtonsType=="Mac"and"rbxassetid://127426072704909"or"maximize",
function()
aw:ToggleFullscreen()
end,
(aw.Topbar.ButtonsType=="Default"and 998 or 999),
true,
Color3.fromHex"#60C762",
aw.Topbar.ButtonsType=="Mac"and 9 or nil
)

local function SetSize(C)
ap(aw.UIElements.Main,0.45,{
Size=not aw.IsFullscreen and B or UDim2.new(
0,
(av.WindUI.ScreenGui.AbsoluteSize.X-20)/av.WindUI.UIScale,
0,
(av.WindUI.ScreenGui.AbsoluteSize.Y-20-52)/av.WindUI.UIScale
),
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()

ap(
aw.UIElements.Main,
0.45,
{Position=not aw.IsFullscreen and A or UDim2.new(0.5,0,0.5,26)},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
end

function aw.ToggleFullscreen(C)
local F=aw.IsFullscreen

z:Set(F)

if not F then
A=aw.UIElements.Main.Position
B=aw.UIElements.Main.Size

aw.CanResize=false
else
if aw.Resizable then
aw.CanResize=true
end
end

aw.IsFullscreen=not F

SetSize(true)
end

an.AddSignal(av.WindUI.ScreenGui:GetPropertyChangedSignal"AbsoluteSize",function()
if aw.IsFullscreen then
SetSize()
end
end)

aw:CreateTopbarButton("Minimize","minus",function()
if aw.Close then
aw:Close()
end

end,(aw.Topbar.ButtonsType=="Default"and 997 or 998),nil,Color3.fromHex"#F4C948")

function aw.OnOpen(C,F)
aw.OnOpenCallback=F
end
function aw.OnClose(C,F)
aw.OnCloseCallback=F
end
function aw.OnDestroy(C,F)
aw.OnDestroyCallback=F
end

if av.WindUI.UseAcrylic then
aw.AcrylicPaint.AddParent(aw.UIElements.Main)
end

function aw.SetIconSize(C,F)
local G
if typeof(F)=="number"then
G=UDim2.new(0,F,0,F)
aw.IconSize=F
elseif typeof(F)=="UDim2"then
G=F
aw.IconSize=F.X.Offset
end

if v then
v.Size=G
end
end

function aw.Open(C)
if aw.Destroyed then
return
end
task.spawn(function()
if aw.OnOpenCallback then
task.spawn(function()
an.SafeCallback(aw.OnOpenCallback)
end)
end

task.wait(0.06)
aw.Closed=false

aw.UIElements.Main.Size=UDim2.new(aw.Size.X.Scale,aw.Size.X.Offset,0,100)

ap(aw.UIElements.Main,0.8,{

Size=aw.Size,
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()

if aw.UIElements.BackgroundGradient then
ap(aw.UIElements.BackgroundGradient,0.2,{
ImageTransparency=0,
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end

aw.UIElements.Main.Background.ImageTransparency=1
ap(aw.UIElements.Main.Background,0.4,{

ImageTransparency=aw.Transparent and av.WindUI.TransparencyValue or 0,
},Enum.EasingStyle.Exponential,Enum.EasingDirection.Out):Play()

if i then
if i:IsA"VideoFrame"then
i.Visible=true
else
ap(i,0.2,{
ImageTransparency=aw.BackgroundImageTransparency,
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end
end

if aw.OpenButtonMain and aw.IsOpenButtonEnabled then
aw.OpenButtonMain:Visible(false)
end

ap(
b,
0.25,
{ImageTransparency=aw.ShadowTransparency},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()

ap(
r,
0.45,
{Size=UDim2.new(0,aw.DragFrameSize,0,4),ImageTransparency=0.8},
Enum.EasingStyle.Exponential,
Enum.EasingDirection.Out
):Play()
z:Set(true)

if aw.Resizable then
ap(
az.ImageLabel,
0.45,
{ImageTransparency=0.8},
Enum.EasingStyle.Exponential,
Enum.EasingDirection.Out
):Play()
aw.CanResize=true
end

aw.CanDropdown=true
aw.UIElements.Main.Visible=true

aw.UIElements.Main:WaitForChild"Main".Visible=true

av.WindUI:ToggleAcrylic(true)

end)
end
function aw.Close(C)
if aw.Destroyed then
return
end

local F={}

if aw.OnCloseCallback then
task.spawn(function()
an.SafeCallback(aw.OnCloseCallback)
end)
end

av.WindUI:ToggleAcrylic(false)

if aw.UIElements.Main and aw.UIElements.Main:WaitForChild"Main"then
aw.UIElements.Main.Main.Visible=false
end

aw.CanDropdown=false
aw.Closed=true

ap(aw.UIElements.Main,0.9,{

Size=UDim2.new(aw.Size.X.Scale,aw.Size.X.Offset,0,0),
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
if aw.UIElements.BackgroundGradient then
ap(aw.UIElements.BackgroundGradient,0.2,{
ImageTransparency=1,
},Enum.EasingStyle.Quint,Enum.EasingDirection.InOut):Play()
end

ap(aw.UIElements.Main.Background,0.3,{

ImageTransparency=1,
},Enum.EasingStyle.Exponential,Enum.EasingDirection.InOut):Play()

if i then
if i:IsA"VideoFrame"then
i.Visible=false
else
ap(i,0.3,{
ImageTransparency=1,
},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
end
end
ap(b,0.25,{ImageTransparency=1},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()

ap(
r,
0.3,
{Size=UDim2.new(0,0,0,4),ImageTransparency=1},
Enum.EasingStyle.Exponential,
Enum.EasingDirection.InOut
):Play()
ap(
az.ImageLabel,
0.3,
{ImageTransparency=1},
Enum.EasingStyle.Exponential,
Enum.EasingDirection.Out
):Play()
z:Set(false)
aw.CanResize=false

task.spawn(function()
task.wait(0.4)

if not aw.Closed then
return
end

aw.UIElements.Main.Visible=false

if aw.OpenButtonMain and not aw.Destroyed and not aw.IsPC and aw.IsOpenButtonEnabled then
aw.OpenButtonMain:Visible(true)
end
end)

function F.Destroy(G)
task.spawn(function()
if aw.OnDestroyCallback then
task.spawn(function()
an.SafeCallback(aw.OnDestroyCallback)
end)
end

if aw.AcrylicPaint and aw.AcrylicPaint.Model then
aw.AcrylicPaint.Model:Destroy()
end

aw.Destroyed=true

task.wait(0.4)

av.WindUI.ScreenGui:Destroy()
av.WindUI.NotificationGui:Destroy()
av.WindUI.DropdownGui:Destroy()
av.WindUI.TooltipGui:Destroy()

an.DisconnectAll()

return
end)
end

return F
end
function aw.Destroy(C)
return aw:Close():Destroy()
end
function aw.Toggle(C)
if aw.Closed then
aw:Open()
else
aw:Close()
end
end

function aw.ToggleTransparency(C,F)

aw.Transparent=F
av.WindUI.Transparent=F

aw.UIElements.Main.Background.ImageTransparency=F and av.WindUI.TransparencyValue or 0

end

function aw.LockAll(C)
for F,G in next,aw.AllElements do
if G.Lock then
G:Lock()
end
end
end
function aw.UnlockAll(C)
for F,G in next,aw.AllElements do
if G.Unlock then
G:Unlock()
end
end
end
function aw.GetLocked(C)
local F={}

for G,H in next,aw.AllElements do
if H.Locked then
table.insert(F,H)
end
end

return F
end
function aw.GetUnlocked(C)
local F={}

for G,H in next,aw.AllElements do
if H.Locked==false then
table.insert(F,H)
end
end

return F
end

function aw.GetUIScale(C,F)
return av.WindUI.UIScale
end

function aw.SetUIScale(C,F)
av.WindUI.UIScale=F
ap(av.WindUI.UIScaleObj,0.2,{Scale=F},Enum.EasingStyle.Quint,Enum.EasingDirection.Out):Play()
return aw
end

function aw.SetToTheCenter(C)
ap(
aw.UIElements.Main,
0.45,
{Position=UDim2.new(0.5,0,0.5,0)},
Enum.EasingStyle.Quint,
Enum.EasingDirection.Out
):Play()
return aw
end

function aw.SetCurrentConfig(C,F)
aw.CurrentConfig=F
end

do
local C=40
local F=al.ViewportSize
local G=Vector2.new(aw.Size.X.Offset,aw.Size.Y.Offset)

if not aw.IsFullscreen and aw.AutoScale then
local H=F.X-(C*2)
local J=F.Y-(C*2)

local L=H/G.X
local M=J/G.Y

local N=math.min(L,M)

local O=0.3
local P=1.0

local Q=math.clamp(N,O,P)

local R=aw:GetUIScale()or 1
local S=0.05

if math.abs(Q-R)>S then
aw:SetUIScale(Q)
end
end
end

if aw.OpenButtonMain and aw.OpenButtonMain.Button then
an.AddSignal(aw.OpenButtonMain.Button.TextButton.MouseButton1Click,function()

aw:Open()
end)
end

an.AddSignal(af.InputBegan,function(C,F)
if F then
return
end

if aw.ToggleKey then
if C.KeyCode==aw.ToggleKey then
aw:Toggle()
end
end
end)

task.spawn(function()

aw:Open()
end)

function aw.EditOpenButton(C,F)
return aw.OpenButtonMain:Edit(F)
end

if aw.OpenButton and typeof(aw.OpenButton)=="table"then
aw:EditOpenButton(aw.OpenButton)
end

local C=a.load'aa'
local F=a.load'ab'
local G=C.Init(aw,av.WindUI,av.WindUI.TooltipGui)
G:OnChange(function(H)
aw.CurrentTab=H
end)

aw.TabModule=G

function aw.Tab(H,J)
J.Parent=aw.UIElements.SideBar.Frame
return G.New(J,av.WindUI.UIScale)
end

function aw.SelectTab(H,J)
G:SelectTab(J)
end

function aw.Section(H,J)
return F.New(
J,
aw.UIElements.SideBar.Frame,
aw.Folder,
av.WindUI.UIScale,
aw
)
end

function aw.IsResizable(H,J)
aw.Resizable=J
aw.CanResize=J
end

function aw.SetPanelBackground(H,J)
if typeof(J)=="boolean"then
aw.HidePanelBackground=J

aw.UIElements.MainBar.Background.Visible=J

if G then
for L,M in next,G.Containers do
M.ScrollingFrame.UIPadding.PaddingTop=UDim.new(0,aw.HidePanelBackground and 20 or 10)
M.ScrollingFrame.UIPadding.PaddingLeft=
UDim.new(0,aw.HidePanelBackground and 20 or 10)
M.ScrollingFrame.UIPadding.PaddingRight=
UDim.new(0,aw.HidePanelBackground and 20 or 10)
M.ScrollingFrame.UIPadding.PaddingBottom=
UDim.new(0,aw.HidePanelBackground and 20 or 10)
end
end
end
end

function aw.Divider(H)
local J=ao("Frame",{
Size=UDim2.new(1,0,0,1),
Position=UDim2.new(0.5,0,0,0),
AnchorPoint=Vector2.new(0.5,0),
BackgroundTransparency=0.9,
ThemeTag={
BackgroundColor3="Text",
},
})
local L=ao("Frame",{
Parent=aw.UIElements.SideBar.Frame,

Size=UDim2.new(1,-7,0,5),
BackgroundTransparency=1,
},{
J,
})

return L
end

local H=a.load'o'
function aw.Dialog(J,L)
local M={
Title=L.Title or"Dialog",
Width=L.Width or 320,
Content=L.Content,
Buttons=L.Buttons or{},

TextPadding=14,
}
local N=H.Create(false,"Dialog",aw,av.WindUI,aw.UIElements.Main.Main)

N.UIElements.Main.Size=UDim2.new(0,M.Width,0,0)

local O=ao("Frame",{
Size=UDim2.new(1,0,1,0),
AutomaticSize="Y",
BackgroundTransparency=1,
Parent=N.UIElements.Main,
},{
ao("UIListLayout",{
FillDirection="Vertical",

Padding=UDim.new(0,N.UIPadding),
}),
})

local P=ao("Frame",{
Size=UDim2.new(1,0,0,0),
AutomaticSize="Y",
BackgroundTransparency=1,
Parent=O,
},{
ao("UIListLayout",{
FillDirection="Horizontal",
Padding=UDim.new(0,N.UIPadding),
VerticalAlignment="Center",
}),
ao("UIPadding",{
PaddingTop=UDim.new(0,M.TextPadding/2),
PaddingLeft=UDim.new(0,M.TextPadding/2),
PaddingRight=UDim.new(0,M.TextPadding/2),
}),
})

local Q
if L.Icon then
Q=an.Image(
L.Icon,
M.Title..":"..L.Icon,
0,
aw,
"Dialog",
true,
L.IconThemed
)
Q.Size=UDim2.new(0,22,0,22)
Q.Parent=P
end

N.UIElements.UIListLayout=ao("UIListLayout",{
Padding=UDim.new(0,12),
FillDirection="Vertical",
HorizontalAlignment="Left",
VerticalFlex="SpaceBetween",
Parent=N.UIElements.Main,
})

ao("UISizeConstraint",{
MinSize=Vector2.new(180,20),
MaxSize=Vector2.new(400,math.huge),
Parent=N.UIElements.Main,
})

N.UIElements.Title=ao("TextLabel",{
Text=M.Title,
TextSize=20,
FontFace=Font.new(an.Font,Enum.FontWeight.SemiBold),
TextXAlignment="Left",
TextWrapped=true,
RichText=true,
Size=UDim2.new(1,Q and-26-N.UIPadding or 0,0,0),
AutomaticSize="Y",
ThemeTag={
TextColor3="Text",
},
BackgroundTransparency=1,
Parent=P,
})
if M.Content then
ao("TextLabel",{
Text=M.Content,
TextSize=18,
TextTransparency=0.4,
TextWrapped=true,
RichText=true,
FontFace=Font.new(an.Font,Enum.FontWeight.Medium),
TextXAlignment="Left",
Size=UDim2.new(1,0,0,0),
AutomaticSize="Y",
LayoutOrder=2,
ThemeTag={
TextColor3="Text",
},
BackgroundTransparency=1,
Parent=O,
},{
ao("UIPadding",{
PaddingLeft=UDim.new(0,M.TextPadding/2),
PaddingRight=UDim.new(0,M.TextPadding/2),
PaddingBottom=UDim.new(0,M.TextPadding/2),
}),
})
end

local R=ao("UIListLayout",{
Padding=UDim.new(0,6),
FillDirection="Horizontal",
HorizontalAlignment="Center",
HorizontalFlex="Fill",
})

local S=ao("Frame",{
Size=UDim2.new(1,0,0,36),
AutomaticSize="None",
BackgroundTransparency=1,
Parent=N.UIElements.Main,
LayoutOrder=4,
},{
R,

})

local T={}

for U,V in next,M.Buttons do
local W=
ar(V.Title,V.Icon,V.Callback,V.Variant,S,N,true)
table.insert(T,W)
W.Size=UDim2.new(1,0,1,0)
end

N:Open()

return N
end

local J=false

aw:CreateTopbarButton("Close","x",function()
if aw.DaphneClose then aw.DaphneClose() return end
if not J then
if not aw.IgnoreAlerts then
J=true

aw:Dialog{

Title="Close Window",
Content="Do you want to close this window? You will not be able to open it again.",
Buttons={
{
Title="Cancel",

Callback=function()
J=false
end,
Variant="Secondary",
},
{
Title="Close Window",

Callback=function()
J=false
aw:Destroy()
end,
Variant="Primary",
},
},
}
else
aw:Destroy()
end
end
end,(aw.Topbar.ButtonsType=="Default"and 999 or 997),nil,Color3.fromHex"#F4695F")

function aw.Tag(L,M)
if aw.UIElements.Main.Main.Topbar.Center.Visible==false then
aw.UIElements.Main.Main.Topbar.Center.Visible=true
end
M.Window=aw
return at:New(M,aw.UIElements.Main.Main.Topbar.Center.Holder)
end

local L=av.WindUI.GenerateGUID()

local function startResizing(M)
if aw.CanResize then
isResizing=true
aA.Active=true
initialSize=aw.UIElements.Main.Size
initialInputPosition=M.Position

ap(az.ImageLabel,0.1,{ImageTransparency=0.35}):Play()

an.AddSignal(M.Changed,function()
if M.UserInputState==Enum.UserInputState.End then
if av.WindUI.CurrentInput and av.WindUI.CurrentInput~=L then
return
end

av.WindUI.CurrentInput=nil

isResizing=false
aA.Active=false

ap(az.ImageLabel,0.17,{ImageTransparency=0.8}):Play()
end
end)
end
end

an.AddSignal(az.InputBegan,function(M)
if
M.UserInputType==Enum.UserInputType.MouseButton1
or M.UserInputType==Enum.UserInputType.Touch
then
if av.WindUI.CurrentInput and av.WindUI.CurrentInput~=L then
return
end
av.WindUI.CurrentInput=L

if aw.CanResize then
startResizing(M)
end
end
end)

an.AddSignal(af.InputChanged,function(M)
if
M.UserInputType==Enum.UserInputType.MouseMovement
or M.UserInputType==Enum.UserInputType.Touch
then
if isResizing and aw.CanResize then
local N=M.Position-initialInputPosition
local O=UDim2.new(0,initialSize.X.Offset+N.X*2,0,initialSize.Y.Offset+N.Y*2)

O=UDim2.new(
O.X.Scale,
math.clamp(O.X.Offset,aw.MinSize.X,aw.MaxSize.X),
O.Y.Scale,
math.clamp(O.Y.Offset,aw.MinSize.Y,aw.MaxSize.Y)
)

ap(aw.UIElements.Main,0.08,{
Size=O,
},Enum.EasingStyle.Quad,Enum.EasingDirection.Out):Play()

aw.Size=O
end
end
end)

an.AddSignal(az.MouseEnter,function()
if av.WindUI.CurrentInput and av.WindUI.CurrentInput~=L then
return
end
if not isResizing then
ap(az.ImageLabel,0.1,{ImageTransparency=0.35}):Play()
end
end)
an.AddSignal(az.MouseLeave,function()
if av.WindUI.CurrentInput and av.WindUI.CurrentInput~=L then
return
end
if not isResizing then
ap(az.ImageLabel,0.17,{ImageTransparency=0.8}):Play()
end
end)

local M=0
local N=0.4
local O
local P=0

function onDoubleClick()
aw:SetToTheCenter()
end

an.AddSignal(r.Frame.MouseButton1Up,function()
local Q=tick()
local R=aw.Position

P=P+1

if P==1 then
M=Q
O=R

task.spawn(function()
task.wait(N)
if P==1 then
P=0
O=nil
end
end)
elseif P==2 then
if Q-M<=N and R==O then
onDoubleClick()
end

P=0
O=nil
M=0
else
P=1
M=Q
O=R
end
end)

if not aw.HideSearchBar then
local Q=a.load'ad'
local R=false

local S=aq("Search","search",aw.UIElements.SideBarContainer,true)
S.Size=UDim2.new(1,-aw.UIPadding/2,0,39)
S.Position=UDim2.new(0,aw.UIPadding/2,0,0)

an.AddSignal(S.MouseButton1Click,function()
if R then
return
end

Q.new(aw.TabModule,aw.UIElements.Main,function()

R=false
if aw.Resizable then
aw.CanResize=true
end

ap(aB,0.1,{ImageTransparency=1}):Play()
aB.Active=false
end)
ap(aB,0.1,{ImageTransparency=0.65}):Play()
aB.Active=true

R=true
aw.CanResize=false
end)
end

function aw.DisableTopbarButtons(Q,R)
for S,T in next,R do
for U,V in next,aw.TopBarButtons do
if V.Name==T then
V.Object.Visible=false
end
end
end
end

return aw
end end end

local aa={
Window=nil,
Theme=nil,
Creator=a.load'd',
LocalizationModule=a.load'e',
NotificationModule=a.load'f',
Themes=nil,
Transparent=false,

TransparencyValue=0.15,

UIScale=1,

ConfigManager=nil,
Version="0.0.0",

OnThemeChangeFunction=nil,

cloneref=nil,
UIScaleObj=nil,

CreateWindow=nil,

CurrentInput=nil,
}

local af=(cloneref or clonereference or function(af)
return af
end)

aa.cloneref=af

local ai=af(game:GetService"HttpService")
local ak=af(game:GetService"Players")
local al=af(game:GetService"CoreGui")
local am=af(game:GetService"RunService")
local an=af(game:GetService"UserInputService")

function aa.GenerateGUID()
return ai:GenerateGUID(false)
end

local ao=aa.GenerateGUID()

attach(aa)
aa.Creator.AddSignal(an.InputBegan,function(ap,aq)

task.defer(function()
if
ap.UserInputType==Enum.UserInputType.MouseButton1
or ap.UserInputType==Enum.UserInputType.Touch
then
if aa.CurrentInput and aa.CurrentInput~=ao then
return
end

aa.CurrentInput=ao

end
end)
end)
aa.Creator.AddSignal(an.InputEnded,function(ap,aq)
if ap.UserInputType==Enum.UserInputType.MouseButton1 or ap.UserInputType==Enum.UserInputType.Touch then
if aa.CurrentInput and aa.CurrentInput~=ao then
return
end

aa.CurrentInput=nil
end
end)

local ap=ak.LocalPlayer or nil

aa.Version="1.6.65"

local as=aa.Creator

local at=as.New

local au=a.load't'

local av=protectgui or(syn and syn.protect_gui)or function()end

local aw=gethui and gethui()or(al or ap:WaitForChild"PlayerGui")

local ax=at("UIScale",{
Scale=aa.UIScale,
})

aa.UIScaleObj=ax

aa.ScreenGui=at("ScreenGui",{
Name="DaphneWindUI",
Parent=aw,
IgnoreGuiInset=true,
ScreenInsets="None",
DisplayOrder=-99999,
},{

at("Folder",{
Name="Window",
}),

at("Folder",{
Name="KeySystem",
}),
at("Folder",{
Name="Popups",
}),
at("Folder",{
Name="ToolTips",
}),
})

aa.NotificationGui=at("ScreenGui",{
Name="DaphneWindUI/Notifications",
Parent=aw,
IgnoreGuiInset=true,
})
aa.DropdownGui=at("ScreenGui",{
Name="DaphneWindUI/Dropdowns",
Parent=aw,
IgnoreGuiInset=true,
})
aa.TooltipGui=at("ScreenGui",{
Name="DaphneWindUI/Tooltips",
Parent=aw,
IgnoreGuiInset=true,
})
av(aa.ScreenGui)
av(aa.NotificationGui)
av(aa.DropdownGui)
av(aa.TooltipGui)

as.Init(aa)

function aa.SetParent(ay,az)
if aa.ScreenGui then
aa.ScreenGui.Parent=az
end
if aa.NotificationGui then
aa.NotificationGui.Parent=az
end
if aa.DropdownGui then
aa.DropdownGui.Parent=az
end
if aa.TooltipGui then
aa.TooltipGui.Parent=az
end
end
math.clamp(aa.TransparencyValue,0,1)

local ay=aa.NotificationModule.Init(aa.NotificationGui)

function aa.Notify(az,aA)
aA.Holder=ay.Frame
aA.Window=aa.Window

return aa.NotificationModule.New(aA)
end

function aa.SetNotificationLower(az,aA)
ay.SetLower(aA)
end

function aa.SetFont(az,aA)
as.UpdateFont(aA)
end

function aa.OnThemeChange(az,aA)
aa.OnThemeChangeFunction=aA
end

function aa.AddTheme(az,aA)
aa.Themes[aA.Name]=aA
return aA
end

function aa.SetTheme(az,aA)
if aa.Themes[aA]then
aa.Theme=aa.Themes[aA]
as.SetTheme(aa.Themes[aA])

if aa.OnThemeChangeFunction then
aa.OnThemeChangeFunction(aA)
end

return aa.Themes[aA]
end
return nil
end

function aa.GetThemes(az)
return aa.Themes
end
function aa.GetCurrentTheme(az)
return aa.Theme.Name
end
function aa.GetTransparency(az)
return aa.Transparent or false
end
function aa.GetWindowSize(az)
return aa.Window.UIElements.Main.Size
end
function aa.Localization(az,aA)
return aa.LocalizationModule:New(aA,as)
end

function aa.SetLanguage(az,aA)
if as.Localization then
return as.SetLanguage(aA)
end
return false
end

function aa.ToggleAcrylic(az,aA)
if aa.Window and aa.Window.AcrylicPaint and aa.Window.AcrylicPaint.Model then
aa.Window.Acrylic=aA
aa.Window.AcrylicPaint.Model.Transparency=aA and 0.98 or 1
if aA then
au.Enable()
else
au.Disable()
end
end
end

function aa.Gradient(az,aA,aB)
local b={}
local d={}

for f,g in next,aA do
local h=tonumber(f)
if h then
h=math.clamp(h/100,0,1)

local i=g.Color
if typeof(i)=="string"and string.sub(i,1,1)=="#"then
i=Color3.fromHex(i)
end

local l=g.Transparency or 0

table.insert(b,ColorSequenceKeypoint.new(h,i))
table.insert(d,NumberSequenceKeypoint.new(h,l))
end
end

table.sort(b,function(f,g)
return f.Time<g.Time
end)
table.sort(d,function(f,g)
return f.Time<g.Time
end)

if#b<2 then
table.insert(b,ColorSequenceKeypoint.new(1,b[1].Value))
table.insert(d,NumberSequenceKeypoint.new(1,d[1].Value))
end

local f={
Color=ColorSequence.new(b),
Transparency=NumberSequence.new(d),
}

if aB then
for g,h in pairs(aB)do
f[g]=h
end
end

return f
end

function aa.Popup(az,aA)
aA.WindUI=aa
return a.load'u'.new(aA,aa.ScreenGui.Popups)
end

aa.Themes=a.load'v'(aa,as)

as.Themes=aa.Themes

aa:SetTheme"Dark"
aa:SetLanguage(as.Language)

function aa.CreateWindow(az,aA)
local aB=a.load'ae'

aA.WindUI=aa
aA.Window=aa.Window
aA.Parent=aa.ScreenGui.Window

if aa.Window then
warn"You cannot create more than one window"
return
end

local d=aa.Themes[aA.Theme or"Dark"]

as.SetTheme(d)

local h=aB(aA)

aa.Transparent=aA.Transparent
aa.Window=h

if aA.Acrylic then
au.init()
end

return h
end

return aa
end)
