--[[
    PLAYER CONTROL | VERSION REORGANISEE

    Organisation : les sections sont séparées par fonctionnalité.
    IMPORTANT : l'ordre d'exécution d'origine est conservé pour préserver
    les dépendances entre fonctions locales et variables.

    CONVENTION POUR AJOUTER UNE FONCTIONNALITE :
      1. Déclarer ses états dans la zone ÉTAT GLOBAL si nécessaire.
      2. Créer son bloc autonome (logique, interface, activation).
      3. Enregistrer ses entrées dans la section RACCOURCIS uniquement.
      4. Ajouter son arrêt/déconnexion dans NETTOYAGE FINAL.
      5. Éviter de modifier les variables et connexions des autres modules.

    SÉCURITÉ : aucun code distant n'est exécuté automatiquement.
    Tout module externe doit être lu et audité avant intégration.
]]

-- SOMMAIRE
-- 01-05 : environnement, état global et interface
-- 06-12 : invisibilité, aimbot, vitesse, noclip, ESP, vol
-- 13   : téléportation, liste joueurs, suivi, stalk et spectate
-- 14-16 : menu, raccourcis clavier et radar
-- 17-19 : respawn, initialisation et déplacement du menu
-- 20-21 : module MM2 et nettoyage final


-- Chargement distant désactivé : module non audité, exécuté automatiquement.


-- ============================================================================
-- 01 | ENVIRONNEMENT ET DÉPENDANCES
-- ============================================================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local ContextActionService = game:GetService("ContextActionService")
local player = Players.LocalPlayer
local mouse = player:GetMouse()
local playerGui = player:WaitForChild("PlayerGui")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local flingActiveTarget = nil
local flingStopRequested = false


-- ============================================================================
-- 02 | INITIALISATION ET NETTOYAGE PRÉALABLE
-- ============================================================================

local oldGui = playerGui:FindFirstChild("MenuGUI")
if oldGui then oldGui:Destroy() end
local oldRadarGui = playerGui:FindFirstChild("RadarGUI")
if oldRadarGui then oldRadarGui:Destroy() end


-- ============================================================================
-- 03 | ÉTAT GLOBAL DU SCRIPT
-- ============================================================================

local flingActiveTarget = nil
local flingStopRequested = false
local flingConnection = nil
local flingVelocity = nil

local FLING_BUTTON_ON  = Color3.fromRGB(0, 0, 0)
local FLING_BUTTON_OFF = Color3.fromRGB(190, 65, 75)

local clickTeleportEnabled = false
local clickTeleportToken = 0
local flying = false
local noclip = false
local espEnabled = false
local aimbotEnabled = false
local menuOpen = false

local speed = 50
local minSpeed = 10
local maxSpeed = 500

local draggingFlightSlider = false

local walkSpeed = 16
local minWalkSpeed = 0
local maxWalkSpeed = 500

local draggingWalkSlider = false
local draggingMenu = false

local dragStart
local panelStartPosition

local keys = {}

local flightConnection
local noclipConnection
local espConnection

local attachment
local linearVelocity
local alignOrientation
local currentHumanoid

-- Animation de vol R15, jouée via l'Animator du personnage.
local FLIGHT_ANIMATION_ID = "rbxassetid://73980801925168"

local flightAnimationTrack = nil
local flightAnimationObject = nil

local collisionStates = {}
local espObjects = {}


-- ============================================================================
-- 03.1 | ÉTAT DU RADAR
-- ============================================================================

local radarEnabled = false
local radarGui = nil
local radarConnection = nil
local radarSound = nil
local radarUpdateTimer = 0
local radarBeepTimer = 0
local radarDots = {}

local RADAR_RANGE = 100
local RADAR_MAX_TARGETS = 20
local RADAR_SIZE = 220
local RADAR_SOUND_ID = "rbxassetid://139867692076286"

-- Effets sonores de téléportation (Creator Store Roblox).
local TELEPORT_CHARGE_SOUND_ID = "rbxassetid://9125980459"
local TELEPORT_SOUND_ID = "rbxassetid://18461233105"

local teleportChargeSound = Instance.new("Sound")
teleportChargeSound.Name = "TeleportChargeSound"
teleportChargeSound.SoundId = TELEPORT_CHARGE_SOUND_ID
teleportChargeSound.Volume = 0.32
teleportChargeSound.PlaybackSpeed = 2.2
teleportChargeSound.Looped = false
teleportChargeSound.Parent = SoundService

local function startTeleportChargeSound()
    teleportChargeSound:Stop()
    teleportChargeSound.TimePosition = 0
    teleportChargeSound:Play()
end

local function stopTeleportChargeSound()
    if teleportChargeSound.IsPlaying then
        teleportChargeSound:Stop()
    end
end

local function playTeleportSound()
    local sound = Instance.new("Sound")
    sound.Name = "TeleportConfirmSound"
    sound.SoundId = TELEPORT_SOUND_ID
    sound.Volume = 0.55
    sound.PlaybackSpeed = 1.15
    sound.PlaybackRegionsEnabled = true
    -- Coupe les ~0,4 premières secondes potentiellement silencieuses.
    sound.PlaybackRegion = NumberRange.new(0.35, 1)
    sound.Parent = SoundService
    sound:Play()
    Debris:AddItem(sound, 5)
end


-- ============================================================================
-- 04 | CONFIGURATION VISUELLE
-- ============================================================================

local DARK = Color3.fromRGB(0, 0, 0)
local PANEL = Color3.fromRGB(5, 5, 7)
local BUTTON = Color3.fromRGB(20, 20, 24)

local GREEN = Color3.fromRGB(55, 190, 135)
local RED = Color3.fromRGB(190, 65, 75)
local WHITE = Color3.fromRGB(245, 245, 250)
local MUTED = Color3.fromRGB(155, 155, 165)
local BORDER = Color3.fromRGB(225, 225, 235)


-- ============================================================================
-- 04.1 | DIMENSIONS DE L’INTERFACE
-- ============================================================================

local PANEL_WIDTH = 840
local PANEL_HEIGHT = 760
local OUTER_PADDING = 24

-- Colonne droite
local RIGHT_X = 390
local RIGHT_W = PANEL_WIDTH - RIGHT_X - OUTER_PADDING

-- Colonne gauche
local LEFT_W = RIGHT_X - OUTER_PADDING - 8
-- ==================================================


-- ============================================================================
-- 05 | INTERFACE PRINCIPALE
-- ============================================================================

local gui = Instance.new("ScreenGui")
gui.Name = "MenuGUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

-- ============================================================================
-- 05.1 | EFFETS CYBERPUNK : SONS DISTINCTS ET EFFETS VISUELS
-- ============================================================================

local CYBER_SOUNDS = {
    uiHover = "rbxassetid://113397864512278",
    uiClick = "rbxassetid://15051647685",
    invisibilityOn = "rbxassetid://9125784073",
    invisibilityOff = "rbxassetid://9041056860",
    flightOn = "rbxassetid://9041056860",
    flightOff = "rbxassetid://137081214744553",
    aimOn = "rbxassetid://75338443",
    aimOff = "rbxassetid://9041056860",
    aimLock = "rbxassetid://137081214744553",
}

local cyberFeedbackObjects = {}
local lastHoverSound = 0
local flightFXAttachment = nil
local flightFXEmitter = nil
local aimReticle = nil

local function playCyberSound(kind, volume)
    local soundId = CYBER_SOUNDS[kind]
    if not soundId then return end

    local sound = Instance.new("Sound")
    sound.Name = "CyberFX_" .. tostring(kind)
    sound.SoundId = soundId
    sound.Volume = volume or 0.3
    sound.Parent = SoundService

    if kind == "invisibilityOn" then
        sound.PlaybackRegionsEnabled = true
        sound.PlaybackRegion = NumberRange.new(0, 1.8)
    end

    sound:Play()
    Debris:AddItem(sound, 5)
end

local function playCyberRing(color, duration, diameter)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local ring = Instance.new("Part")
    ring.Name = "CyberEnergyRing"
    ring.Shape = Enum.PartType.Cylinder
    ring.Material = Enum.Material.Neon
    ring.Color = color
    ring.Transparency = 0.18
    ring.Anchored = true
    ring.CanCollide = false
    ring.CanTouch = false
    ring.CanQuery = false
    ring.Size = Vector3.new(0.18, 2, 2)
    ring.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, 0, math.rad(90))
    ring.Parent = Workspace

    TweenService:Create(
        ring,
        TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        {Size = Vector3.new(0.18, diameter, diameter), Transparency = 1}
    ):Play()
    Debris:AddItem(ring, duration + 0.15)
end

local function playInvisibilityVisual(enabled)
    local character = player.Character
    if not character then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "CyberInvisibilityPulse"
    highlight.Adornee = character
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.FillColor = enabled and Color3.fromRGB(0, 245, 220) or Color3.fromRGB(160, 255, 245)
    highlight.OutlineColor = Color3.fromRGB(220, 255, 255)
    highlight.FillTransparency = 0.42
    highlight.OutlineTransparency = 0.05
    highlight.Parent = character

    -- Effet limité à la silhouette du personnage : aucun anneau/disque au sol.
    highlight.FillTransparency = 1
    highlight.OutlineTransparency = 0.08
    TweenService:Create(
        highlight,
        TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {OutlineTransparency = 1}
    ):Play()
    Debris:AddItem(highlight, 0.95)
end

local function setFlightVisual(enabled)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    if enabled then
        playCyberRing(Color3.fromRGB(70, 170, 255), 0.8, 16)

        if flightFXAttachment then flightFXAttachment:Destroy() end
        flightFXAttachment = Instance.new("Attachment")
        flightFXAttachment.Name = "CyberFlightAttachment"
        flightFXAttachment.Position = Vector3.new(0, -1.2, 0)
        flightFXAttachment.Parent = root

        flightFXEmitter = Instance.new("ParticleEmitter")
        flightFXEmitter.Name = "CyberFlightTrail"
        flightFXEmitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        flightFXEmitter.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(90, 190, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 90, 255))
        })
        flightFXEmitter.LightEmission = 0.85
        flightFXEmitter.Rate = 24
        flightFXEmitter.Lifetime = NumberRange.new(0.25, 0.55)
        flightFXEmitter.Speed = NumberRange.new(0.5, 2)
        flightFXEmitter.SpreadAngle = Vector2.new(180, 180)
        flightFXEmitter.Acceleration = Vector3.new(0, -3, 0)
        flightFXEmitter.Size = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.22),
            NumberSequenceKeypoint.new(1, 0)
        })
        flightFXEmitter.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.12),
            NumberSequenceKeypoint.new(1, 1)
        })
        flightFXEmitter.Parent = flightFXAttachment
    else
        playCyberRing(Color3.fromRGB(150, 120, 255), 0.55, 9)
        if flightFXEmitter then
            flightFXEmitter.Enabled = false
            flightFXEmitter:Destroy()
            flightFXEmitter = nil
        end
        if flightFXAttachment then
            flightFXAttachment:Destroy()
            flightFXAttachment = nil
        end
    end
end

local function setAimVisual(enabled)
    -- Réticule supprimé : l'ESP rouge du joueur locké sert d'indicateur.
end

local function cyberFeedback(kind, message, accent, volume)
    -- Aucun toast personnalisé : les notifications natives Roblox restent seules.
    if kind == "invisibilityOn" or kind == "invisibilityOff" then
        playCyberSound(kind, 0.38)
        playInvisibilityVisual(kind == "invisibilityOn")
    elseif kind == "flightOn" or kind == "flightOff" then
        playCyberSound(kind, 0.38)
        setFlightVisual(kind == "flightOn")
    elseif kind == "aimOn" or kind == "aimOff" then
        playCyberSound(kind, 0.38)
        setAimVisual(kind == "aimOn")
    elseif kind == "aimLock" then
        playCyberSound(kind, 0.25)
    end
end

local function attachCyberButtonFeedback(button)
    if not button or not button:IsA("GuiButton") then return end

    button.MouseEnter:Connect(function()
        local now = os.clock()
        if now - lastHoverSound < 0.055 then return end
        lastHoverSound = now
        playCyberSound("uiHover", 0.1)
    end)

    button.MouseButton1Click:Connect(function()
        playCyberSound("uiClick", 0.16)
    end)
end


-- PANNEAU PRINCIPAL
local panel = Instance.new("Frame")
panel.Name = "MainPanel"
panel.Size = UDim2.fromOffset(PANEL_WIDTH, 0)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.BackgroundColor3 = PANEL
panel.BackgroundTransparency = 0.18
panel.ClipsDescendants = true
panel.Visible = false
panel.ZIndex = 5
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = BORDER
panelStroke.Thickness = 1
panelStroke.Transparency = 0.15
panelStroke.Parent = panel

-- BARRE DE TITRE
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Position = UDim2.fromOffset(OUTER_PADDING, 8)
titleBar.Size = UDim2.new(1, -OUTER_PADDING * 2, 0, 42)
titleBar.BackgroundTransparency = 1
titleBar.Active = true
titleBar.ZIndex = 6
titleBar.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -55, 1, 0)
title.Position = UDim2.fromOffset(2, 0)
title.BackgroundTransparency = 1
title.Text = "PLAYER CONTROL"
title.TextColor3 = WHITE
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 7
title.Parent = titleBar

-- SÉPARATEUR DU TITRE
local titleSeparator = Instance.new("Frame")
titleSeparator.Position = UDim2.fromOffset(OUTER_PADDING, 55)
titleSeparator.Size = UDim2.new(1, -OUTER_PADDING * 2, 0, 1)
titleSeparator.BackgroundColor3 = BORDER
titleSeparator.BorderSizePixel = 0
titleSeparator.ZIndex = 7
titleSeparator.Parent = panel

-- CRÉATION DES BOUTONS
local function createButton(name, text, position, size, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Text = text
    button.Position = position
    button.Size = size
    button.BackgroundColor3 = color
    button.BackgroundTransparency = 0.08
    button.TextColor3 = WHITE
    button.TextSize = 13
    button.Font = Enum.Font.GothamBold
    button.AutoButtonColor = true
    button.ZIndex = 7
    button.Parent = panel

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = button

    local stroke = Instance.new("UIStroke")
    stroke.Color = WHITE
    stroke.Thickness = 1
    stroke.Transparency = 0.78
    stroke.Parent = button

    attachCyberButtonFeedback(button)
    return button
end


-- ============================================================================
-- 06 | FONCTIONNALITÉ : INVISIBILITÉ
-- ============================================================================

-- Fonctionnement repris du script fourni :
-- 1) transparence partielle des parties visibles ;
-- 2) déplacement temporaire du HumanoidRootPart pendant une frame ;
-- 3) activation par le bouton ou la touche G.

local invisibilityEnabled = false
local invisibilityParts = {}
local invisibilityOriginalTransparency = {}
local invisibilityLocalHighlight = nil
local invisibilityHeartbeat
local invisibilityKeyConnection
local invisibilityMovementSuppressed = false
local invisibilityStalkActive = false
local invisibilityTeleportPending = false
local invisibilityDisplacementActive = false
local invisibilityOriginalCFrame = nil
local invisibilityOriginalCameraOffset = nil

local invisibilityButton = createButton(
    "InvisibilityToggle",
    "INVISIBLE : OFF",
    UDim2.fromOffset(OUTER_PADDING, 650),
    UDim2.fromOffset(LEFT_W, 38),
    RED
)
invisibilityButton.Visible = true
invisibilityButton.ZIndex = 20

-- ============================================================================
-- 06.1 | RÉGLAGE DU CHAMP DE VISION (FOV)
-- ============================================================================

local camera = Workspace.CurrentCamera
local minCameraFOV = 40
local maxCameraFOV = 120
local defaultCameraFOV = 70
local cameraFOV = camera and camera.FieldOfView or defaultCameraFOV
local draggingFOVSlider = false

local fovTitle = Instance.new("TextLabel")
fovTitle.Name = "CameraFOVTitle"
fovTitle.Position = UDim2.fromOffset(OUTER_PADDING + 2, 65)
fovTitle.Size = UDim2.fromOffset(LEFT_W - 70, 20)
fovTitle.BackgroundTransparency = 1
fovTitle.Text = "CHAMP DE VISION (FOV)"
fovTitle.TextColor3 = WHITE
fovTitle.Font = Enum.Font.GothamBold
fovTitle.TextSize = 11
fovTitle.TextXAlignment = Enum.TextXAlignment.Left
fovTitle.ZIndex = 20
fovTitle.Parent = panel

local fovValueLabel = Instance.new("TextLabel")
fovValueLabel.Name = "CameraFOVValue"
fovValueLabel.Position = UDim2.new(0, OUTER_PADDING + LEFT_W - 62, 0, 65)
fovValueLabel.Size = UDim2.fromOffset(60, 20)
fovValueLabel.BackgroundTransparency = 1
fovValueLabel.Text = tostring(math.round(cameraFOV)) .. "°"
fovValueLabel.TextColor3 = Color3.fromRGB(0, 235, 210)
fovValueLabel.Font = Enum.Font.GothamBold
fovValueLabel.TextSize = 11
fovValueLabel.TextXAlignment = Enum.TextXAlignment.Right
fovValueLabel.ZIndex = 20
fovValueLabel.Parent = panel

local fovSlider = Instance.new("Frame")
fovSlider.Name = "CameraFOVSlider"
fovSlider.Position = UDim2.fromOffset(OUTER_PADDING, 99)
fovSlider.Size = UDim2.fromOffset(LEFT_W - 80, 7)
fovSlider.BackgroundColor3 = BUTTON
fovSlider.BorderSizePixel = 0
fovSlider.Active = true
fovSlider.ZIndex = 20
fovSlider.Parent = panel

local fovSliderCorner = Instance.new("UICorner")
fovSliderCorner.CornerRadius = UDim.new(1, 0)
fovSliderCorner.Parent = fovSlider

local fovResetButton = createButton(
    "CameraFOVReset",
    "RESET",
    UDim2.fromOffset(OUTER_PADDING + LEFT_W - 68, 90),
    UDim2.fromOffset(68, 24),
    Color3.fromRGB(35, 55, 66)
)
fovResetButton.TextSize = 10
fovResetButton.ZIndex = 20

local fovSliderFill = Instance.new("Frame")
fovSliderFill.Name = "Fill"
fovSliderFill.Size = UDim2.new(
    math.clamp((cameraFOV - minCameraFOV) / (maxCameraFOV - minCameraFOV), 0, 1),
    0, 1, 0
)
fovSliderFill.BackgroundColor3 = GREEN
fovSliderFill.BorderSizePixel = 0
fovSliderFill.ZIndex = 21
fovSliderFill.Parent = fovSlider

local fovFillCorner = Instance.new("UICorner")
fovFillCorner.CornerRadius = UDim.new(1, 0)
fovFillCorner.Parent = fovSliderFill

local fovKnob = Instance.new("Frame")
fovKnob.Name = "Knob"
fovKnob.AnchorPoint = Vector2.new(0.5, 0.5)
fovKnob.Position = UDim2.new(fovSliderFill.Size.X.Scale, 0, 0.5, 0)
fovKnob.Size = UDim2.fromOffset(14, 14)
fovKnob.BackgroundColor3 = WHITE
fovKnob.BorderSizePixel = 0
fovKnob.ZIndex = 22
fovKnob.Parent = fovSlider

local fovKnobCorner = Instance.new("UICorner")
fovKnobCorner.CornerRadius = UDim.new(1, 0)
fovKnobCorner.Parent = fovKnob

local function updateCameraFOVFromPosition(inputPosition)
    local currentCamera = Workspace.CurrentCamera
    if not currentCamera then return end

    local absolutePosition = fovSlider.AbsolutePosition
    local absoluteSize = fovSlider.AbsoluteSize
    if absoluteSize.X <= 0 then return end

    local alpha = math.clamp(
        (inputPosition.X - absolutePosition.X) / absoluteSize.X,
        0, 1
    )
    cameraFOV = math.round(minCameraFOV + alpha * (maxCameraFOV - minCameraFOV))
    currentCamera.FieldOfView = cameraFOV
    fovValueLabel.Text = tostring(cameraFOV) .. "°"
    fovSliderFill.Size = UDim2.new(alpha, 0, 1, 0)
    fovKnob.Position = UDim2.new(alpha, 0, 0.5, 0)
end

local function beginFOVDrag(input)
    draggingFOVSlider = true
    updateCameraFOVFromPosition(input.Position)
end

fovResetButton.MouseButton1Click:Connect(function()
    cameraFOV = defaultCameraFOV
    local currentCamera = Workspace.CurrentCamera
    if currentCamera then
        currentCamera.FieldOfView = defaultCameraFOV
    end

    local alpha = math.clamp(
        (defaultCameraFOV - minCameraFOV) / (maxCameraFOV - minCameraFOV),
        0, 1
    )
    fovValueLabel.Text = tostring(defaultCameraFOV) .. "°"
    fovSliderFill.Size = UDim2.new(alpha, 0, 1, 0)
    fovKnob.Position = UDim2.new(alpha, 0, 0.5, 0)
end)

fovSlider.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        beginFOVDrag(input)
    end
end)

fovKnob.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        beginFOVDrag(input)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not draggingFOVSlider then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        updateCameraFOVFromPosition(input.Position)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        draggingFOVSlider = false
    end
end)

local fovSeparator = Instance.new("Frame")
fovSeparator.Name = "FOVSeparator"
fovSeparator.Position = UDim2.fromOffset(OUTER_PADDING, 126)
fovSeparator.Size = UDim2.fromOffset(LEFT_W, 1)
fovSeparator.BackgroundColor3 = BORDER
fovSeparator.BorderSizePixel = 0
fovSeparator.ZIndex = 7
fovSeparator.Parent = panel

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    local currentCamera = Workspace.CurrentCamera
    if currentCamera then
        currentCamera.FieldOfView = cameraFOV
    end
end)

-- Maintient le FOV choisi après la mise à jour de la caméra Roblox.
-- La priorité Last évite que le CameraModule réapplique la valeur standard ensuite.
RunService:BindToRenderStep(
    "PlayerControlPersistentFOV",
    Enum.RenderPriority.Last.Value,
    function()
        local currentCamera = Workspace.CurrentCamera
        if currentCamera and math.abs(currentCamera.FieldOfView - cameraFOV) > 0.01 then
            currentCamera.FieldOfView = cameraFOV
        end
    end
)

local invisibilityCharacter
local invisibilityHumanoid
local invisibilityRootPart

local function collectInvisibilityParts(character)
    table.clear(invisibilityParts)
    table.clear(invisibilityOriginalTransparency)
    for _, object in ipairs(character:GetDescendants()) do
        -- Les BasePart incluent explicitement la tête et les pièces d'accessoires.
        -- Les Decal/Texture incluent notamment le visage appliqué sur la tête.
        if object:IsA("BasePart")
            or object:IsA("Decal")
            or object:IsA("Texture") then
            table.insert(invisibilityParts, object)
            invisibilityOriginalTransparency[object] = object.Transparency
        end
    end
end

local function updateInvisibilityCharacter(character)
    invisibilityCharacter = character
    invisibilityHumanoid = character:WaitForChild("Humanoid")
    invisibilityRootPart = character:WaitForChild("HumanoidRootPart")
    collectInvisibilityParts(character)
end

local function setInvisibilityVisualState(enabled)
    invisibilityButton.Text = enabled and "INVISIBLE : ON" or "INVISIBLE : OFF"
    invisibilityButton.BackgroundColor3 = enabled and GREEN or RED
end

local function setInvisibilityLocalHighlight(enabled)
    if invisibilityLocalHighlight then
        invisibilityLocalHighlight:Destroy()
        invisibilityLocalHighlight = nil
    end

    if not enabled or not invisibilityCharacter then return end

    -- Contour discret créé côté client : le personnage reste repérable par son
    -- propriétaire sans annuler sa forte translucidité.
    local highlight = Instance.new("Highlight")
    highlight.Name = "LocalInvisibilityOutline"
    highlight.Adornee = invisibilityCharacter
    highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    highlight.FillTransparency = 1
    highlight.OutlineColor = Color3.fromRGB(90, 235, 220)
    highlight.OutlineTransparency = 0.48
    highlight.Parent = invisibilityCharacter
    invisibilityLocalHighlight = highlight
end

local function toggleInvisibility()
    if not invisibilityCharacter
        or not invisibilityCharacter.Parent
        or not invisibilityHumanoid
        or not invisibilityRootPart
        or not invisibilityHumanoid.Parent then
        return
    end

    invisibilityEnabled = not invisibilityEnabled

    for _, part in ipairs(invisibilityParts) do
        if part and part.Parent then
            local original = invisibilityOriginalTransparency[part] or 0
            -- 0.88 = personnage très translucide, mais encore perceptible localement.
            part.Transparency = invisibilityEnabled and math.max(original, 0.88) or original
        end
    end
    setInvisibilityLocalHighlight(invisibilityEnabled)
    setInvisibilityVisualState(invisibilityEnabled)
    cyberFeedback(
        invisibilityEnabled and "invisibilityOn" or "invisibilityOff",
        invisibilityEnabled and "CAMOUFLAGE ACTIVÉ" or "CAMOUFLAGE DÉSACTIVÉ",
        Color3.fromRGB(70, 235, 190)
    )
end

local function stopInvisibility()
    invisibilityEnabled = false

    for _, part in ipairs(invisibilityParts) do
        if part and part.Parent then
            part.Transparency = invisibilityOriginalTransparency[part] or 0
        end
    end
    setInvisibilityLocalHighlight(false)

    if invisibilityDisplacementActive and invisibilityRootPart and invisibilityRootPart.Parent and invisibilityOriginalCFrame then
        invisibilityRootPart.CFrame = invisibilityOriginalCFrame
    end
    invisibilityDisplacementActive = false
    invisibilityOriginalCFrame = nil
    invisibilityOriginalCameraOffset = nil
    setInvisibilityVisualState(false)
end

-- Met en pause le déplacement temporaire pendant les actions qui
-- doivent utiliser la position réelle du personnage (Stalk / TP).
local function refreshInvisibilityMovementSuppression()
    invisibilityMovementSuppressed =
        invisibilityStalkActive or invisibilityTeleportPending

    if invisibilityMovementSuppressed and invisibilityDisplacementActive then
        local rootPart = invisibilityRootPart
        local humanoid = invisibilityHumanoid

        if rootPart and rootPart.Parent and invisibilityOriginalCFrame then
            local temporaryPosition = invisibilityOriginalCFrame.Position
                + Vector3.new(0, -200000, 0)

            -- Ne restaure pas l'ancienne position si une autre fonction
            -- a déjà déplacé le personnage (par exemple une téléportation).
            if (rootPart.Position - temporaryPosition).Magnitude < 50 then
                rootPart.CFrame = invisibilityOriginalCFrame
            end
        end

        if humanoid and humanoid.Parent and invisibilityOriginalCameraOffset then
            humanoid.CameraOffset = invisibilityOriginalCameraOffset
        end

        invisibilityDisplacementActive = false
    end
end

local function suspendInvisibilityMovement(reason)
    if reason == "stalk" then
        invisibilityStalkActive = true
    elseif reason == "teleport" then
        invisibilityTeleportPending = true
    end

    refreshInvisibilityMovementSuppression()
end

local function resumeInvisibilityMovement(reason)
    if reason == "stalk" then
        invisibilityStalkActive = false
    elseif reason == "teleport" then
        invisibilityTeleportPending = false
    end

    refreshInvisibilityMovementSuppression()
end

-- Déplacement temporaire du HumanoidRootPart, repris du script
-- dans lequel l'invisibilité fonctionnait.
invisibilityHeartbeat = RunService.Heartbeat:Connect(function()
    if invisibilityEnabled and invisibilityCharacter and invisibilityCharacter.Parent then
        local head = invisibilityCharacter:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            local originalHeadTransparency = invisibilityOriginalTransparency[head] or 0
            head.Transparency = math.max(originalHeadTransparency, 0.88)

            for _, faceObject in ipairs(head:GetChildren()) do
                if faceObject:IsA("Decal") or faceObject:IsA("Texture") then
                    local originalFaceTransparency = invisibilityOriginalTransparency[faceObject] or 0
                    faceObject.Transparency = math.max(originalFaceTransparency, 0.88)
                end
            end
        end
    end

    if not invisibilityEnabled
        or invisibilityMovementSuppressed
        or invisibilityDisplacementActive then
        return
    end

    local rootPart = invisibilityRootPart
    local humanoid = invisibilityHumanoid

    if not rootPart or not rootPart.Parent
        or not humanoid or not humanoid.Parent then
        return
    end

    local originalCFrame = rootPart.CFrame
    local originalCameraOffset = humanoid.CameraOffset
    local temporaryCFrame = originalCFrame * CFrame.new(0, -200000, 0)

    invisibilityOriginalCFrame = originalCFrame
    invisibilityOriginalCameraOffset = originalCameraOffset
    invisibilityDisplacementActive = true

    rootPart.CFrame = temporaryCFrame

    humanoid.CameraOffset = temporaryCFrame:ToObjectSpace(
        CFrame.new(originalCFrame.Position)
    ).Position

    RunService.RenderStepped:Wait()

    if rootPart.Parent and humanoid.Parent then
        if invisibilityDisplacementActive
            and (rootPart.Position - temporaryCFrame.Position).Magnitude < 50 then
            rootPart.CFrame = originalCFrame
        end

        humanoid.CameraOffset = originalCameraOffset
    end

    invisibilityDisplacementActive = false
    invisibilityOriginalCFrame = nil
    invisibilityOriginalCameraOffset = nil
end)

-- Le déplacement est suspendu pendant Stalk et les téléportations,
-- via suspendInvisibilityMovement() / resumeInvisibilityMovement().

invisibilityButton.MouseButton1Click:Connect(toggleInvisibility)

invisibilityKeyConnection = UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end

    if input.KeyCode == Enum.KeyCode.G then
        toggleInvisibility()
    end
end)

-- Initialisation et réinitialisation après réapparition.
if player.Character then
    updateInvisibilityCharacter(player.Character)
end

player.CharacterAdded:Connect(function(character)
    stopInvisibility()
    updateInvisibilityCharacter(character)
end)


-- ============================================================================
-- 07 | FONCTIONNALITÉ : AIMBOT
-- ============================================================================

local aimbotButton = createButton(
    "AimbotToggle", "AIMBOT : OFF",
    UDim2.fromOffset(OUTER_PADDING, 542),
    UDim2.fromOffset(LEFT_W, 38), RED
)

local aimConnection = nil
local holdingAim = false
local aimbotLockedTarget = nil
local stopAimTracking

-- Trouve le joueur vivant le plus proche du curseur
local function getNearestToMouse()
    local camera = workspace.CurrentCamera
    if not camera then return end

    local mousePosition = UserInputService:GetMouseLocation()

    local nearestPlayer
    local nearestHead
    local nearestDistance = math.huge

    for _, target in ipairs(Players:GetPlayers()) do
        if target ~= player then
            local targetCharacter = target.Character
            local head = targetCharacter
                and targetCharacter:FindFirstChild("UpperTorso") -- Changer par Head pour viser la tête
            local humanoid = targetCharacter
                and targetCharacter:FindFirstChildOfClass("Humanoid")

            if head and humanoid and humanoid.Health > 0 then
                local screenPos, onScreen =
                    camera:WorldToScreenPoint(head.Position)

                if onScreen then
                    local distance = (Vector2.new(
                        screenPos.X,
                        screenPos.Y
                    ) - mousePosition).Magnitude

                    if distance < nearestDistance then
                        nearestDistance = distance
                        nearestPlayer = target
                        nearestHead = head
                    end
                end
            end
        end
    end

    return nearestPlayer, nearestHead
end

-- Suivi continu de la cible
local function startAimTracking()
    if aimConnection then return end

    cyberFeedback("aimLock", "VERROUILLAGE DE CIBLE", Color3.fromRGB(255, 65, 125), 0.18)

    aimConnection = RunService.RenderStepped:Connect(function()
        if not aimbotEnabled or not holdingAim then
            stopAimTracking()
            return
        end

        local targetPlayer, head = getNearestToMouse()

        if not targetPlayer or not head then
            aimbotLockedTarget = nil
            return
        end

        aimbotLockedTarget = targetPlayer

        local camera = workspace.CurrentCamera
        if not camera then return end

        camera.CFrame = CFrame.lookAt(camera.CFrame.Position, head.Position)
    end)
end

stopAimTracking = function()
    holdingAim = false
    aimbotLockedTarget = nil

    if aimConnection then
        aimConnection:Disconnect()
        aimConnection = nil
    end
end

aimbotButton.MouseButton1Click:Connect(function()
    aimbotEnabled = not aimbotEnabled
    aimbotButton.Text = aimbotEnabled and "AIMBOT : ON" or "AIMBOT : OFF"
    aimbotButton.BackgroundColor3 = aimbotEnabled and GREEN or RED

    if not aimbotEnabled then
        stopAimTracking()
    end
    cyberFeedback(
        aimbotEnabled and "aimOn" or "aimOff",
        aimbotEnabled and "SYSTÈME DE VISÉE ARMÉ" or "SYSTÈME DE VISÉE ARRÊTÉ",
        Color3.fromRGB(255, 65, 125)
    )
end)

UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        if aimbotEnabled then
            holdingAim = true
            startAimTracking()
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        holdingAim = false
        stopAimTracking()
        if aimbotEnabled then
            playCyberSound("aimOff", 0.1)
        end
    end
end)

-- SÉPARATEUR ENTRE VITESSE DE VOL ET VITESSE DE MARCHE
local separator = Instance.new("Frame")
separator.Position = UDim2.fromOffset(OUTER_PADDING, 251)
separator.Size = UDim2.fromOffset(LEFT_W, 1)
separator.BackgroundColor3 = BORDER
separator.BorderSizePixel = 0
separator.ZIndex = 7
separator.Parent = panel


-- ============================================================================
-- 08 | FONCTIONNALITÉ : VITESSE DE MARCHE
-- ============================================================================

local walkTitle = Instance.new("TextLabel")
walkTitle.Position = UDim2.fromOffset(OUTER_PADDING + 2, 267)
walkTitle.Size = UDim2.fromOffset(LEFT_W, 25)
walkTitle.BackgroundTransparency = 1
walkTitle.Text = "VITESSE DE MARCHE"
walkTitle.TextColor3 = WHITE
walkTitle.Font = Enum.Font.GothamBold
walkTitle.TextSize = 13
walkTitle.TextXAlignment = Enum.TextXAlignment.Left
walkTitle.ZIndex = 7
walkTitle.Parent = panel

local walkSpeedLabel = Instance.new("TextLabel")
walkSpeedLabel.Position = UDim2.fromOffset(OUTER_PADDING + 2, 296)
walkSpeedLabel.Size = UDim2.fromOffset(130, 20)
walkSpeedLabel.BackgroundTransparency = 1
walkSpeedLabel.Text = "Valeur : 16"
walkSpeedLabel.TextColor3 = MUTED
walkSpeedLabel.Font = Enum.Font.Gotham
walkSpeedLabel.TextSize = 12
walkSpeedLabel.TextXAlignment = Enum.TextXAlignment.Left
walkSpeedLabel.ZIndex = 7
walkSpeedLabel.Parent = panel

-- CURSEUR DE VITESSE DE MARCHE
local sliderBackground = Instance.new("Frame")
sliderBackground.Name = "WalkSpeedSlider"
sliderBackground.Position = UDim2.fromOffset(OUTER_PADDING, 322)
sliderBackground.Size = UDim2.fromOffset(LEFT_W, 7)
sliderBackground.BackgroundColor3 = BUTTON
sliderBackground.BorderSizePixel = 0
sliderBackground.Active = true
sliderBackground.ZIndex = 7
sliderBackground.Parent = panel

local sliderBackgroundCorner = Instance.new("UICorner")
sliderBackgroundCorner.CornerRadius = UDim.new(1, 0)
sliderBackgroundCorner.Parent = sliderBackground

local walkSliderStroke = Instance.new("UIStroke")
walkSliderStroke.Color = WHITE
walkSliderStroke.Thickness = 1
walkSliderStroke.Transparency = 0.78
walkSliderStroke.Parent = sliderBackground

local sliderFill = Instance.new("Frame")
sliderFill.Name = "SliderFill"
sliderFill.Size = UDim2.new(0, 0, 1, 0)
sliderFill.BackgroundColor3 = GREEN
sliderFill.BorderSizePixel = 0
sliderFill.ZIndex = 8
sliderFill.Parent = sliderBackground

local sliderFillCorner = Instance.new("UICorner")
sliderFillCorner.CornerRadius = UDim.new(1, 0)
sliderFillCorner.Parent = sliderFill

local sliderKnob = Instance.new("TextButton")
sliderKnob.Name = "SliderKnob"
sliderKnob.Size = UDim2.fromOffset(16, 16)
sliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
sliderKnob.Position = UDim2.new(0, 0, 0.5, 0)
sliderKnob.BackgroundColor3 = WHITE
sliderKnob.Text = ""
sliderKnob.AutoButtonColor = false
sliderKnob.ZIndex = 9
sliderKnob.Parent = sliderBackground

local sliderKnobCorner = Instance.new("UICorner")
sliderKnobCorner.CornerRadius = UDim.new(1, 0)
sliderKnobCorner.Parent = sliderKnob

-- SAISIE MANUELLE
local walkSpeedInput = Instance.new("TextBox")
walkSpeedInput.Name = "WalkSpeedInput"
walkSpeedInput.Position = UDim2.fromOffset(OUTER_PADDING, 348)
walkSpeedInput.Size = UDim2.fromOffset(LEFT_W, 34)
walkSpeedInput.BackgroundColor3 = BUTTON
walkSpeedInput.BackgroundTransparency = 0.05
walkSpeedInput.TextColor3 = WHITE
walkSpeedInput.PlaceholderColor3 = MUTED
walkSpeedInput.PlaceholderText = "Entrer une vitesse..."
walkSpeedInput.Text = "16"
walkSpeedInput.ClearTextOnFocus = false
walkSpeedInput.Font = Enum.Font.Gotham
walkSpeedInput.TextSize = 12
walkSpeedInput.ZIndex = 7
walkSpeedInput.Parent = panel

local inputCorner = Instance.new("UICorner")
inputCorner.CornerRadius = UDim.new(0, 7)
inputCorner.Parent = walkSpeedInput

local inputStroke = Instance.new("UIStroke")
inputStroke.Color = BORDER
inputStroke.Thickness = 1
inputStroke.Transparency = 0.4
inputStroke.Parent = walkSpeedInput

-- PRÉRÉGLAGES
local presetsLabel = Instance.new("TextLabel")
presetsLabel.Position = UDim2.fromOffset(OUTER_PADDING + 2, 392)
presetsLabel.Size = UDim2.fromOffset(LEFT_W, 22)
presetsLabel.BackgroundTransparency = 1
presetsLabel.Text = "PRÉRÉGLAGES"
presetsLabel.TextColor3 = MUTED
presetsLabel.Font = Enum.Font.GothamBold
presetsLabel.TextSize = 11
presetsLabel.TextXAlignment = Enum.TextXAlignment.Left
presetsLabel.ZIndex = 7
presetsLabel.Parent = panel


-- APPLICATION ET MAINTIEN DE LA VITESSE

getgenv().WalkSpeedValue = walkSpeed

local walkSpeedConnection

local function applyWalkSpeed()
    local character = player.Character
    if not character then return end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end

    currentHumanoid = humanoid
    humanoid.WalkSpeed = getgenv().WalkSpeedValue

    -- Évite de multiplier les connexions
    if walkSpeedConnection then
        walkSpeedConnection:Disconnect()
        walkSpeedConnection = nil
    end

    -- Maintient la vitesse choisie
    walkSpeedConnection = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if humanoid.Parent and humanoid.WalkSpeed ~= getgenv().WalkSpeedValue then
            humanoid.WalkSpeed = getgenv().WalkSpeedValue
        end
    end)
end

local function updateWalkSpeed(value)
    walkSpeed = math.clamp(
        math.round(value),
        minWalkSpeed,
        maxWalkSpeed
    )

    getgenv().WalkSpeedValue = walkSpeed

    walkSpeedLabel.Text = "Valeur : " .. walkSpeed
    walkSpeedInput.Text = tostring(walkSpeed)

    local percentage = walkSpeed / maxWalkSpeed

    sliderFill.Size = UDim2.new(percentage, 0, 1, 0)
    sliderKnob.Position = UDim2.new(percentage, 0, 0.5, 0)

    applyWalkSpeed()
end


-- GESTION DU RESPAWN

player.CharacterAdded:Connect(function(character)
    local humanoid = character:WaitForChild("Humanoid")

    currentHumanoid = humanoid
    applyWalkSpeed()
end)

-- BOUTONS PRÉRÉGLÉS
local presets = {16, 18, 20, 22, 24}

for index, value in ipairs(presets) do
    local presetButton = createButton(
        "WalkSpeedPreset" .. value,
        tostring(value),
        UDim2.fromOffset(OUTER_PADDING + (index - 1) * 67, 418),
        UDim2.fromOffset(60, 32),
        BUTTON
    )

    presetButton.TextSize = 12

    presetButton.MouseButton1Click:Connect(function()
        updateWalkSpeed(value)
        cyberFeedback("speed", "VITESSE : " .. tostring(value), Color3.fromRGB(70, 235, 190), 0.16)
    end)
end

-- SAISIE MANUELLE
local function submitWalkSpeed()
    local value = tonumber(walkSpeedInput.Text)

    if not value then
        walkSpeedInput.Text = tostring(walkSpeed)
        return
    end

    updateWalkSpeed(value)
    cyberFeedback("speed", "VITESSE APPLIQUÉE", Color3.fromRGB(70, 235, 190), 0.16)
end

walkSpeedInput.Focused:Connect(function()
    playCyberSound("uiFocus", 0.07)
end)

walkSpeedInput.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        submitWalkSpeed()
    end
end)

-- DÉPLACEMENT DU CURSEUR
local function setWalkSpeedFromPosition(inputPosition)
    local sliderPosition = sliderBackground.AbsolutePosition
    local sliderSize = sliderBackground.AbsoluteSize

    local percentage = math.clamp(
        (inputPosition.X - sliderPosition.X) / sliderSize.X,
        0,
        1
    )

    updateWalkSpeed(percentage * maxWalkSpeed)
end

local function beginSliderDrag(input)
    draggingWalkSlider = true
    setWalkSpeedFromPosition(input.Position)
end

sliderKnob.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        beginSliderDrag(input)
    end
end)

sliderBackground.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        beginSliderDrag(input)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not draggingWalkSlider then return end

    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        setWalkSpeedFromPosition(input.Position)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        if draggingWalkSlider then
            draggingWalkSlider = false
            cyberFeedback("slider", "VITESSE DE MARCHE MODIFIÉE", Color3.fromRGB(70, 235, 190), 0.13)
        end
    end
end)

-- SÉPARATEUR ENTRE VITESSE DE MARCHE ET LES AUTRES CONTRÔLES
local controlsSeparator = Instance.new("Frame")
controlsSeparator.Position = UDim2.fromOffset(OUTER_PADDING, 468)
controlsSeparator.Size = UDim2.fromOffset(LEFT_W, 1)
controlsSeparator.BackgroundColor3 = BORDER
controlsSeparator.BorderSizePixel = 0
controlsSeparator.ZIndex = 7
controlsSeparator.Parent = panel


-- ============================================================================
-- 09 | FONCTIONNALITÉ : NOCLIP
-- ============================================================================

local noclipButton = createButton(
    "NoclipToggle", "NOCLIP : OFF",
    UDim2.fromOffset(OUTER_PADDING, 596),
    UDim2.fromOffset(LEFT_W, 38), RED
)

local function restoreCollisions()
    for part, originalValue in pairs(collisionStates) do
        if part and part.Parent then
            part.CanCollide = originalValue
        end
    end

    table.clear(collisionStates)
end

local function stopNoclip()
    local wasActive = noclip
    noclip = false

    if noclipConnection then
        noclipConnection:Disconnect()
        noclipConnection = nil
    end

    restoreCollisions()

    noclipButton.Text = "NOCLIP : OFF"
    noclipButton.BackgroundColor3 = RED
    if wasActive then
        cyberFeedback("noclipOff", "PHASAGE DÉSACTIVÉ", Color3.fromRGB(120, 155, 255))
    end
end

local function startNoclip()
    if noclip then return end

    noclip = true

    noclipConnection = RunService.Stepped:Connect(function()
        if not noclip then return end

        local character = player.Character
        if not character then return end

        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                if collisionStates[part] == nil then
                    collisionStates[part] = part.CanCollide
                end

                part.CanCollide = false
            end
        end
    end)

    noclipButton.Text = "NOCLIP : ON"
    noclipButton.BackgroundColor3 = GREEN
    cyberFeedback("noclipOn", "PHASAGE ACTIVÉ", Color3.fromRGB(120, 155, 255))
end

-- ÉTAT INITIAL FORCÉ : OFF
stopNoclip()

-- ACTIVATION UNIQUEMENT AU CLIC
noclipButton.MouseButton1Click:Connect(function()
    if noclip then
        stopNoclip()
    else
        startNoclip()
    end
end)

-- ESP

-- ============================================================================
-- 10 | FONCTIONNALITÉ : ESP JOUEURS
-- ============================================================================

local espButton = createButton(
    "ESPToggle", "ESP : OFF",
    UDim2.fromOffset(OUTER_PADDING, 488),
    UDim2.fromOffset(LEFT_W, 38), RED
)


local onMM2 = false
local inRound = false

local espFolder = nil

local function removeLegacyESP()
    for _, target in ipairs(Players:GetPlayers()) do
        local character = target.Character

        if character then
            for _, object in ipairs(character:GetDescendants()) do
                if object.Name == "ESPHighlight"
                    or object.Name == "NameTag" then
                    object:Destroy()
                end
            end
        end
    end
end

removeLegacyESP()

local function removeESP()
    if espFolder then
        espFolder:Destroy()
        espFolder = nil
    end

    table.clear(espObjects)
end

local function createESPFolder()
    removeESP()

    espFolder = Instance.new("Folder")
    espFolder.Name = "LocalESPContainer"
    espFolder.Parent = gui
end

local function createESP(target)
    if not espFolder then return end
    if target == player then return end

    local character = target.Character
    if not character then return end

    local head = character:FindFirstChild("Head")
    local humanoid = character:FindFirstChildOfClass("Humanoid")

    if not head or not humanoid then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "LocalESPHighlight"
    highlight.Adornee = character
    highlight.FillColor = WHITE
    highlight.OutlineColor = WHITE
    highlight.FillTransparency = 0.6
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Enabled = true
    highlight.Parent = espFolder

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "LocalESPNameTag"
    billboard.Adornee = head
    billboard.Size = UDim2.fromOffset(180, 35)
    billboard.StudsOffset = Vector3.new(0, 2, 0)
    billboard.AlwaysOnTop = true
    billboard.Enabled = true
    billboard.Parent = espFolder

    local label = Instance.new("TextLabel")
    label.Name = "TagLabel"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.TextColor3 = WHITE
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.TextStrokeTransparency = 0.3
    label.Parent = billboard

    espObjects[target] = {
        character = character,
        highlight = highlight,
        billboard = billboard,
        label = label
    }
end

local function getMM2RoleColor(target)
    -- Les couleurs spéciales ne s'appliquent que pendant une manche MM2 active.
    if not onMM2 or not inRound then
        return nil
    end

    local character = target.Character
    local backpack = target:FindFirstChild("Backpack")

    local function hasNamedTool(names)
        for _, container in ipairs({character, backpack}) do
            if container then
                for _, object in ipairs(container:GetDescendants()) do
                    if object:IsA("Tool") then
                        for _, toolName in ipairs(names) do
                            if object.Name == toolName then
                                return true
                            end
                        end
                    end
                end
            end
        end
        return false
    end

    if hasNamedTool({"Knife", "MurdererKnife", "KnifeTool"}) then
        return Color3.fromRGB(255, 0, 0)
    end

    if hasNamedTool({"Gun", "Revolver", "SheriffGun", "Pistol"}) then
        return Color3.fromRGB(0, 110, 255)
    end

    -- Joueur sans arme identifiée pendant une manche : innocent.
    return Color3.fromRGB(255, 255, 255)
end

local function updateESP()
    if not espEnabled or not espFolder then return end

    local localCharacter = player.Character
    local localRoot = localCharacter
        and localCharacter:FindFirstChild("HumanoidRootPart")

    if not localRoot then return end

    for _, target in ipairs(Players:GetPlayers()) do
        if target ~= player then
            local character = target.Character

            local humanoid = character
                and character:FindFirstChildOfClass("Humanoid")

            local root = character
                and character:FindFirstChild("HumanoidRootPart")

            local objects = espObjects[target]

            if character and humanoid and root then

                if not objects
                    or objects.character ~= character
                    or not objects.highlight.Parent
                    or not objects.billboard.Parent then

                    if objects then
                        if objects.highlight then
                            objects.highlight:Destroy()
                        end

                        if objects.billboard then
                            objects.billboard:Destroy()
                        end
                    end

                    espObjects[target] = nil
                    createESP(target)
                    objects = espObjects[target]
                end

                if objects then
                    local distance = (localRoot.Position - root.Position).Magnitude
                    local health = math.floor(humanoid.Health)

                    objects.label.Text = string.format("%s | %.0f studs | HP %d", target.Name, distance, health)

                    if target == aimbotLockedTarget then
                        -- Joueur verrouillé par l'aimbot : ESP rouge
                        objects.highlight.FillColor = Color3.fromRGB(255, 0, 0)
                        objects.highlight.OutlineColor = Color3.fromRGB(255, 40, 40)
                        objects.label.TextColor3 = Color3.fromRGB(255, 60, 60)
                    else
                        local roleColor = getMM2RoleColor(target)

                        if roleColor then
                            objects.highlight.FillColor = roleColor
                            objects.highlight.OutlineColor = roleColor
                            objects.label.TextColor3 = roleColor
                        else
                            objects.highlight.FillColor = humanoid.Health > 0
                                and Color3.fromRGB(214, 92, 117)
                                or Color3.fromRGB(100, 45, 65)
                            objects.highlight.OutlineColor = WHITE
                            objects.label.TextColor3 = WHITE
                        end
                    end

                    objects.highlight.Enabled = true
                    objects.billboard.Enabled = true
                end
            elseif objects then
                if objects.highlight then
                    objects.highlight:Destroy()
                end

                if objects.billboard then
                    objects.billboard:Destroy()
                end

                espObjects[target] = nil
            end
        end
    end
end

local function stopESP()
    local wasActive = espEnabled
    espEnabled = false

    if espConnection then
        espConnection:Disconnect()
        espConnection = nil
    end

    removeESP()

    espButton.Text = "ESP : OFF"
    espButton.BackgroundColor3 = RED
    if wasActive then
        cyberFeedback("espOff", "SCAN VISUEL ARRÊTÉ", Color3.fromRGB(0, 220, 255))
    end
end

local function startESP()
    if espEnabled then return end

    espEnabled = true

    createESPFolder()
    updateESP()

    espConnection = RunService.Heartbeat:Connect(function()
        updateESP()
    end)

    espButton.Text = "ESP : ON"
    espButton.BackgroundColor3 = GREEN
    cyberFeedback("espOn", "SCAN VISUEL ACTIF", Color3.fromRGB(0, 220, 255))
end

espButton.MouseButton1Click:Connect(function()
    if espEnabled then
        stopESP()
    else
        startESP()
    end
end)


-- ============================================================================
-- 11 | FONCTIONNALITÉ : DÉTECTION DU GUN DROP
-- ============================================================================

-- Détecte le GunDrop dans Workspace sans bouton d'activation.

local gunESPTag = nil
local gunESPConnection = nil

local function getDroppedGunPart()
    -- Recherche aussi dans les dossiers/modèles imbriqués.
    local droppedGun = Workspace:FindFirstChild("GunDrop", true)
    if not droppedGun then
        return nil
    end

    if droppedGun:IsA("BasePart") then
        return droppedGun
    end

    if droppedGun:IsA("Model") and droppedGun.PrimaryPart then
        return droppedGun.PrimaryPart
    end

    return droppedGun:FindFirstChildWhichIsA("BasePart", true)
end

local function removeGunESP()
    if gunESPTag then
        gunESPTag:Destroy()
        gunESPTag = nil
    end
end

local function createGunESP(target)
    removeGunESP()

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "LocalGunDropESP"
    billboard.Adornee = target
    billboard.Size = UDim2.fromOffset(190, 38)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = target

    local label = Instance.new("TextLabel")
    label.Name = "GunDropLabel"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "SHERIFF GUN"
    label.TextColor3 = Color3.fromRGB(242, 190, 100)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    label.TextStrokeTransparency = 0.2
    label.Parent = billboard

    gunESPTag = billboard
    cyberFeedback("gunDrop", "OBJET DÉTECTÉ : GUN DROP", Color3.fromRGB(255, 190, 80), 0.2)
end

local function updateGunESP()
    local droppedGunPart = getDroppedGunPart()

    if droppedGunPart then
        if not gunESPTag
            or not gunESPTag.Parent
            or gunESPTag.Adornee ~= droppedGunPart then
            createGunESP(droppedGunPart)
        end
    else
        removeGunESP()
    end
end

-- Le suivi reste actif automatiquement pendant toute la session.
gunESPConnection = RunService.Heartbeat:Connect(updateGunESP)

-- Vérification immédiate au lancement, au cas où l'arme serait déjà au sol.
task.defer(updateGunESP)

local function stopGunESP()
    if gunESPConnection then
        gunESPConnection:Disconnect()
        gunESPConnection = nil
    end

    removeGunESP()
end

Players.PlayerRemoving:Connect(function(target)
    local objects = espObjects[target]

    if objects then
        if objects.highlight then
            objects.highlight:Destroy()
        end

        if objects.billboard then
            objects.billboard:Destroy()
        end
    end

    espObjects[target] = nil
end)


-- ============================================================================
-- 12 | FONCTIONNALITÉ : VOL
-- ============================================================================

local flyButton = createButton(
    "FlyToggle", "VOL : OFF",
    UDim2.fromOffset(OUTER_PADDING, 146),
    UDim2.fromOffset(LEFT_W, 38), RED
)

local speedLabel = Instance.new("TextLabel")
speedLabel.Position = UDim2.fromOffset(OUTER_PADDING + 2, 198)
speedLabel.Size = UDim2.fromOffset(150, 20)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "VITESSE VOL : " .. speed
speedLabel.TextColor3 = WHITE
speedLabel.Font = Enum.Font.GothamBold
speedLabel.TextSize = 12
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.ZIndex = 7
speedLabel.Parent = panel

-- CURSEUR DE VITESSE DE VOL
local flightSlider = Instance.new("Frame")
flightSlider.Name = "FlightSpeedSlider"
flightSlider.Position = UDim2.fromOffset(OUTER_PADDING, 229)
flightSlider.Size = UDim2.fromOffset(LEFT_W, 7)
flightSlider.BackgroundColor3 = BUTTON
flightSlider.BorderSizePixel = 0
flightSlider.Active = true
flightSlider.ZIndex = 7
flightSlider.Parent = panel

local flightSliderCorner = Instance.new("UICorner")
flightSliderCorner.CornerRadius = UDim.new(1, 0)
flightSliderCorner.Parent = flightSlider

local flightSliderStroke = Instance.new("UIStroke")
flightSliderStroke.Color = WHITE
flightSliderStroke.Thickness = 1
flightSliderStroke.Transparency = 0.78
flightSliderStroke.Parent = flightSlider

local flightSliderFill = Instance.new("Frame")
flightSliderFill.Name = "SliderFill"
flightSliderFill.Size = UDim2.new(0, 0, 1, 0)
flightSliderFill.BackgroundColor3 = GREEN
flightSliderFill.BorderSizePixel = 0
flightSliderFill.ZIndex = 8
flightSliderFill.Parent = flightSlider

local flightFillCorner = Instance.new("UICorner")
flightFillCorner.CornerRadius = UDim.new(1, 0)
flightFillCorner.Parent = flightSliderFill

local flightSliderKnob = Instance.new("TextButton")
flightSliderKnob.Name = "SliderKnob"
flightSliderKnob.Size = UDim2.fromOffset(16, 16)
flightSliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
flightSliderKnob.Position = UDim2.new(0, 0, 0.5, 0)
flightSliderKnob.BackgroundColor3 = WHITE
flightSliderKnob.Text = ""
flightSliderKnob.AutoButtonColor = false
flightSliderKnob.ZIndex = 9
flightSliderKnob.Parent = flightSlider

local flightKnobCorner = Instance.new("UICorner")
flightKnobCorner.CornerRadius = UDim.new(1, 0)
flightKnobCorner.Parent = flightSliderKnob

local function updateSpeed()
    speedLabel.Text = "VITESSE VOL : " .. speed

    local percentage = (speed - minSpeed) / (maxSpeed - minSpeed)

    flightSliderFill.Size = UDim2.new(percentage, 0, 1, 0)
    flightSliderKnob.Position = UDim2.new(percentage, 0, 0.5, 0)
end

local function updateFlightSpeed(value)
    speed = math.clamp(
        math.round(value),
        minSpeed,
        maxSpeed
    )

    updateSpeed()
end

local function setFlightSpeedFromPosition(inputPosition)
    local sliderPosition = flightSlider.AbsolutePosition
    local sliderSize = flightSlider.AbsoluteSize

    local percentage = math.clamp(
        (inputPosition.X - sliderPosition.X) / sliderSize.X,
        0,
        1
    )

    updateFlightSpeed(
        minSpeed + percentage * (maxSpeed - minSpeed)
    )
end

local function beginFlightSliderDrag(input)
    draggingFlightSlider = true
    setFlightSpeedFromPosition(input.Position)
end

flightSliderKnob.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        beginFlightSliderDrag(input)
    end
end)

flightSlider.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        beginFlightSliderDrag(input)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not draggingFlightSlider then return end

    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

        setFlightSpeedFromPosition(input.Position)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        if draggingFlightSlider then
            draggingFlightSlider = false
            cyberFeedback("slider", "PUISSANCE DE VOL MODIFIÉE", Color3.fromRGB(100, 190, 255), 0.13)
        end
    end
end)

updateSpeed()

local function stopFlight()
    local wasActive = flying
    flying = false

    if flightAnimationTrack then
        pcall(function()
            flightAnimationTrack:Stop(0.2)
            flightAnimationTrack:Destroy()
        end)
        flightAnimationTrack = nil
    end

    if flightAnimationObject then
        flightAnimationObject:Destroy()
        flightAnimationObject = nil
    end


    if flightConnection then
        flightConnection:Disconnect()
        flightConnection = nil
    end

    if linearVelocity then
        linearVelocity:Destroy()
        linearVelocity = nil
    end

    if alignOrientation then
        alignOrientation:Destroy()
        alignOrientation = nil
    end

    if attachment then
        attachment:Destroy()
        attachment = nil
    end

    if currentHumanoid and currentHumanoid.Parent then
        currentHumanoid.PlatformStand = false
        currentHumanoid.AutoRotate = true
        currentHumanoid:ChangeState(
            Enum.HumanoidStateType.GettingUp
        )
    end

    currentHumanoid = nil

    flyButton.Text = "VOL : OFF"
    flyButton.BackgroundColor3 = RED
    if wasActive then
        cyberFeedback("flightOff", "PROPULSEURS COUPÉS", Color3.fromRGB(100, 190, 255))
    end
end

local function startFlight()
    local character = player.Character
    if not character then return end

    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")

    if not root or not humanoid or humanoid.Health <= 0 then
        return
    end

    flying = true
    currentHumanoid = humanoid

    -- Le personnage joueur doit déjà posséder un Animator créé côté serveur.
    -- C'est le même chemin que dans le script d'emotes : LoadAnimation puis Play.
    if humanoid.RigType == Enum.HumanoidRigType.R15 then
        -- L'Animator du personnage est normalement créé côté serveur.
        -- On attend sa réplication au lieu de le rechercher une seule fois.
        local animator = humanoid:WaitForChild("Animator", 5)

        if animator and animator:IsA("Animator") and animator:IsDescendantOf(character) then
            flightAnimationObject = Instance.new("Animation")
            flightAnimationObject.AnimationId = FLIGHT_ANIMATION_ID

            local loaded, track = pcall(function()
                return animator:LoadAnimation(flightAnimationObject)
            end)

            if loaded and track then
                flightAnimationTrack = track
                flightAnimationTrack.Priority = Enum.AnimationPriority.Action3
                flightAnimationTrack.Looped = true
                flightAnimationTrack:Play(0.1, 1, 1)
            else
                warn("[Player Control] Animation Superman inaccessible : vérifie les permissions de l'asset.")
                flightAnimationObject:Destroy()
                flightAnimationObject = nil
            end
        else
            warn("[Player Control] Animator introuvable après 5 secondes : animation de vol non lancée.")
        end
    else
        warn("[Player Control] L'animation de vol choisie nécessite un rig R15.")
    end

    humanoid.PlatformStand = true
    humanoid.AutoRotate = false
    humanoid:ChangeState(Enum.HumanoidStateType.Physics)

    attachment = Instance.new("Attachment")
    attachment.Parent = root

    linearVelocity = Instance.new("LinearVelocity")
    linearVelocity.Attachment0 = attachment
    linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
    linearVelocity.VectorVelocity = Vector3.zero
    linearVelocity.MaxForce = math.huge
    linearVelocity.Parent = root

    alignOrientation = Instance.new("AlignOrientation")
    alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
    alignOrientation.Attachment0 = attachment
    alignOrientation.CFrame = root.CFrame
    alignOrientation.MaxTorque = math.huge
    alignOrientation.Responsiveness = 20
    alignOrientation.Parent = root

    -- Mouvement inertiel : accélération progressive et décélération amortie.
    local currentFlightVelocity = root.AssemblyLinearVelocity
    local FLIGHT_ACCELERATION = 1.5
    local FLIGHT_DECELERATION = 3.0
    local FLIGHT_TURN_RESPONSIVENESS = 18

    alignOrientation.Responsiveness = FLIGHT_TURN_RESPONSIVENESS

    flightConnection = RunService.RenderStepped:Connect(function(deltaTime)
        if not flying or not root.Parent then
            stopFlight()
            return
        end

        local camera = workspace.CurrentCamera
        if not camera then return end

        local direction = Vector3.zero
        local strafeInput = 0

        if keys[Enum.KeyCode.W] or keys[Enum.KeyCode.Z] then
            direction += camera.CFrame.LookVector
        end

        if keys[Enum.KeyCode.S] then
            direction -= camera.CFrame.LookVector
        end

        if keys[Enum.KeyCode.D] then
            direction += camera.CFrame.RightVector
            strafeInput += 1
        end

        if keys[Enum.KeyCode.A] or keys[Enum.KeyCode.Q] then
            direction -= camera.CFrame.RightVector
            strafeInput -= 1
        end

        if keys[Enum.KeyCode.Space] then
            direction += Vector3.new(0, 1, 0)
        end

        if keys[Enum.KeyCode.LeftControl] then
            direction -= Vector3.new(0, 1, 0)
        end

        if direction.Magnitude > 1 then
            direction = direction.Unit
        end

        local targetVelocity = direction * speed
        local response = direction.Magnitude > 0
            and FLIGHT_ACCELERATION
            or FLIGHT_DECELERATION

        -- Transition indépendante du framerate.
        local alpha = 1 - math.exp(-response * math.max(deltaTime, 0))
        currentFlightVelocity = currentFlightVelocity:Lerp(targetVelocity, alpha)
        linearVelocity.VectorVelocity = currentFlightVelocity

        -- Le personnage reste vertical : seule sa direction horizontale suit la caméra.
        -- L'inclinaison verticale de la caméra n'entraîne plus le corps.
        local cameraDirection = camera.CFrame.LookVector
        local horizontalDirection = Vector3.new(cameraDirection.X, 0, cameraDirection.Z)

        if horizontalDirection.Magnitude < 0.001 then
            local rootDirection = root.CFrame.LookVector
            horizontalDirection = Vector3.new(rootDirection.X, 0, rootDirection.Z)
        end

        local targetOrientation = CFrame.lookAt(
            root.Position,
            root.Position + horizontalDirection.Unit
        )

        alignOrientation.CFrame = targetOrientation
    end)

    flyButton.Text = "VOL : ON"
    flyButton.BackgroundColor3 = GREEN
    cyberFeedback("flightOn", "PROPULSEURS ACTIVÉS", Color3.fromRGB(100, 190, 255))
end

flyButton.MouseButton1Click:Connect(function()
    if flying then
        stopFlight()
    else
        startFlight()
    end
end)


-- ============================================================================
-- 13 | FONCTIONNALITÉ : TÉLÉPORTATION ET LISTE DES JOUEURS
-- ============================================================================


local clickTeleportButton = createButton(
    "ClickTeleportToggle",
    "CLIC-TP : OFF",
    UDim2.fromOffset(OUTER_PADDING, 704),
    UDim2.fromOffset(LEFT_W, 38),
    RED
)
clickTeleportButton.TextSize = 12

-- État visuel partagé entre le bouton et la touche F7.
local cancelClickTeleportHold
local function setClickTeleportEnabled(enabled)
    clickTeleportEnabled = enabled

    clickTeleportButton.Text = clickTeleportEnabled
        and "CLIC-TP : ON"
        or "CLIC-TP : OFF"

    clickTeleportButton.BackgroundColor3 = clickTeleportEnabled
        and GREEN
        or RED

    -- Désactiver CLIC-TP annule toute téléportation encore en attente.
    if not clickTeleportEnabled then
        clickTeleportToken += 1
        cancelClickTeleportHold()
    end

    cyberFeedback(
        clickTeleportEnabled and "clickTpOn" or "clickTpOff",
        clickTeleportEnabled and "CLIC-TP ARMÉ" or "CLIC-TP DÉSACTIVÉ",
        Color3.fromRGB(65, 255, 150)
    )
end

clickTeleportButton.MouseButton1Click:Connect(function()
    setClickTeleportEnabled(not clickTeleportEnabled)
end)

-- CLIC-TP : maintenir le clic pendant 0,5 s pour confirmer la téléportation.
-- Le cercle néon et le spectre du personnage se chargent simultanément.
local CLICK_TP_HOLD_DURATION = 0.5
local CLICK_TP_RING_RADIUS = 2.8
local CLICK_TP_RING_SEGMENTS = 64
local CLICK_TP_RING_COLOR = Color3.fromRGB(55, 255, 145)
local CLICK_TP_GHOST_COLOR = Color3.fromRGB(85, 255, 175)
local CLICK_TP_TRACK_COLOR = Color3.fromRGB(22, 105, 68)

local clickTeleportHold = nil
local clickTeleportIndicator = nil
local clickTeleportIndicatorConnection = nil

local function clearClickTeleportIndicator()
    if clickTeleportIndicatorConnection then
        clickTeleportIndicatorConnection:Disconnect()
        clickTeleportIndicatorConnection = nil
    end

    if clickTeleportIndicator then
        clickTeleportIndicator:Destroy()
        clickTeleportIndicator = nil
    end
end

local function createClickTeleportGhost(folder, targetCFrame)
    local character = player.Character
    if not character then return nil end

    -- Aperçu holographique : le personnage réel n'est jamais modifié.
    local wasArchivable = character.Archivable
    character.Archivable = true
    local ghost = character:Clone()
    character.Archivable = wasArchivable

    if not ghost then return nil end

    ghost.Name = "ClickTeleportCharacterPreview"

    local parts = {}
    local decals = {}

    for _, object in ipairs(ghost:GetDescendants()) do
        if object:IsA("Script")
            or object:IsA("LocalScript")
            or object:IsA("ModuleScript")
            or object:IsA("Humanoid")
            or object:IsA("Animator")
            or object:IsA("Tool") then
            object:Destroy()
        elseif object:IsA("BasePart") then
            table.insert(parts, {
                instance = object,
                originalTransparency = object.Transparency
            })

            object.Anchored = true
            object.CanCollide = false
            object.CanTouch = false
            object.CanQuery = false
            object.CastShadow = false
            object.Material = Enum.Material.ForceField
            object.Color = CLICK_TP_GHOST_COLOR
        elseif object:IsA("Decal") or object:IsA("Texture") then
            table.insert(decals, {
                instance = object,
                originalTransparency = object.Transparency
            })
        end
    end

    local highlight = Instance.new("Highlight")
    highlight.Name = "TeleportGhostGlow"
    highlight.Adornee = ghost
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.FillColor = CLICK_TP_GHOST_COLOR
    highlight.OutlineColor = Color3.fromRGB(210, 255, 230)
    highlight.FillTransparency = 0.94
    highlight.OutlineTransparency = 0.18
    highlight.Parent = ghost

    ghost.Parent = folder

    local root = character:FindFirstChild("HumanoidRootPart")
    local rotation = root and root.CFrame.Rotation or CFrame.identity
    local previewPosition = targetCFrame.Position + Vector3.new(0, 3, 0)
    local previewCFrame = CFrame.new(previewPosition) * rotation
    ghost:PivotTo(previewCFrame)

    return {
        model = ghost,
        highlight = highlight,
        parts = parts,
        decals = decals,
        baseCFrame = previewCFrame
    }
end

local function createClickTeleportIndicator(position, targetCFrame)
    clearClickTeleportIndicator()

    local folder = Instance.new("Folder")
    folder.Name = "ClickTeleportLoadingPreview"
    folder.Parent = Workspace
    clickTeleportIndicator = folder

    local dots = {}

    -- Trajectoire directionnelle verte, dans le style pointillé de Stalk.
    local directionParts = {}
    local directionColor = Color3.fromRGB(55, 255, 145)
    local directionDashLength = 1.8
    local directionDashGap = 1.2
    local directionDashSpacing = directionDashLength + directionDashGap
    local directionThickness = 0.12
    local directionMaxDashes = 150

    local function createDirectionPart(name, size)
        local part = Instance.new("Part")
        part.Name = name
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.CastShadow = false
        part.Material = Enum.Material.Neon
        part.Color = directionColor
        part.Size = size
        part.Parent = folder
        return part
    end

    local function updateDirectionArrow(origin, destination)
        local direction = destination - origin
        local distance = direction.Magnitude
        if distance < 0.2 then
            for _, part in ipairs(directionParts) do
                part.Transparency = 1
            end
            return
        end

        local unitDirection = direction.Unit
        local dashCount = math.min(
            math.ceil(distance / directionDashSpacing) + 1,
            directionMaxDashes
        )

        while #directionParts < dashCount do
            table.insert(directionParts, createDirectionPart(
                "TeleportDirectionDash",
                Vector3.new(directionThickness, directionThickness, directionDashLength)
            ))
        end

        local animationOffset = (os.clock() * 5) % directionDashSpacing
        for index, part in ipairs(directionParts) do
            if index <= dashCount then
                local offset = ((index - 1) * directionDashSpacing + animationOffset)
                    % (dashCount * directionDashSpacing)

                if offset < distance then
                    local segmentLength = math.min(directionDashLength, distance - offset)
                    local segmentPosition = origin + unitDirection * (offset + segmentLength / 2)
                    part.Size = Vector3.new(
                        directionThickness,
                        directionThickness,
                        segmentLength
                    )
                    part.CFrame = CFrame.lookAt(
                        segmentPosition,
                        segmentPosition + unitDirection
                    )
                    part.Transparency = 0.08
                else
                    part.Transparency = 1
                end
            else
                part.Transparency = 1
            end
        end

        -- Deux branches forment une pointe orientée vers la destination.
        local tip = destination
        local up = Vector3.yAxis
        if math.abs(unitDirection:Dot(up)) > 0.92 then
            up = Vector3.xAxis
        end
        local side = unitDirection:Cross(up).Unit
        local arrowLength = 1.15
        local arrowWidth = 0.62
        local arrowEnds = {
            tip - unitDirection * arrowLength + side * arrowWidth,
            tip - unitDirection * arrowLength - side * arrowWidth
        }

        for index = 1, 2 do
            local arrowPartIndex = dashCount + index
            if not directionParts[arrowPartIndex] then
                directionParts[arrowPartIndex] = createDirectionPart(
                    "TeleportDirectionArrowHead",
                    Vector3.new(directionThickness * 1.5, directionThickness * 1.5, 1)
                )
            end

            local arrowPart = directionParts[arrowPartIndex]
            local endpoint = arrowEnds[index]
            local armVector = endpoint - tip
            local armLength = armVector.Magnitude
            arrowPart.Size = Vector3.new(
                directionThickness * 1.5,
                directionThickness * 1.5,
                armLength
            )
            arrowPart.CFrame = CFrame.lookAt(
                (tip + endpoint) / 2,
                endpoint
            )
            arrowPart.Transparency = 0
        end

        for index = dashCount + 3, #directionParts do
            directionParts[index].Transparency = 1
        end
    end

    -- Lumière diffuse au sol, plus discrète que les éléments du premier plan.
    local glowAnchor = Instance.new("Part")
    glowAnchor.Name = "LoadingGlow"
    glowAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
    glowAnchor.Anchored = true
    glowAnchor.CanCollide = false
    glowAnchor.CanTouch = false
    glowAnchor.CanQuery = false
    glowAnchor.Transparency = 1
    glowAnchor.Position = position + Vector3.new(0, 0.08, 0)
    glowAnchor.Parent = folder

    local pointLight = Instance.new("PointLight")
    pointLight.Color = CLICK_TP_RING_COLOR
    pointLight.Brightness = 1.4
    pointLight.Range = 10
    pointLight.Shadows = false
    pointLight.Parent = glowAnchor

    -- Anneau de fond : il reste visible pendant toute la durée du chargement.
    for index = 1, CLICK_TP_RING_SEGMENTS do
        local angle = ((index - 1) / CLICK_TP_RING_SEGMENTS) * math.pi * 2
        local dot = Instance.new("Part")
        dot.Name = "LoadingSegment"
        dot.Size = Vector3.new(0.13, 0.075, 0.34)
        dot.Anchored = true
        dot.CanCollide = false
        dot.CanTouch = false
        dot.CanQuery = false
        dot.CastShadow = false
        dot.Material = Enum.Material.Neon
        dot.Color = CLICK_TP_TRACK_COLOR
        dot.Transparency = 0.18
        dot.CFrame = CFrame.new(
            position + Vector3.new(
                math.cos(angle) * CLICK_TP_RING_RADIUS,
                0.10,
                math.sin(angle) * CLICK_TP_RING_RADIUS
            )
        ) * CFrame.Angles(0, -angle + math.pi / 2, 0)
        dot.Parent = folder

        table.insert(dots, dot)
    end

    -- Tête lumineuse qui parcourt l'anneau dans le sens du chargement.
    local runner = Instance.new("Part")
    runner.Name = "LoadingRunner"
    runner.Shape = Enum.PartType.Ball
    runner.Size = Vector3.new(0.34, 0.34, 0.34)
    runner.Anchored = true
    runner.CanCollide = false
    runner.CanTouch = false
    runner.CanQuery = false
    runner.CastShadow = false
    runner.Material = Enum.Material.Neon
    runner.Color = Color3.fromRGB(225, 255, 238)
    runner.Position = position + Vector3.new(0, 0.18, -CLICK_TP_RING_RADIUS)
    runner.Parent = folder

    local runnerLight = Instance.new("PointLight")
    runnerLight.Color = CLICK_TP_RING_COLOR
    runnerLight.Brightness = 1.8
    runnerLight.Range = 7
    runnerLight.Shadows = false
    runnerLight.Parent = runner

    local ghostData = createClickTeleportGhost(folder, targetCFrame)

    return dots, ghostData, runner, runnerLight, pointLight, updateDirectionArrow
end

cancelClickTeleportHold = function()
    clickTeleportHold = nil
    stopTeleportChargeSound()
    clearClickTeleportIndicator()
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed or not clickTeleportEnabled then return end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    if clickTeleportHold then return end

    local targetCFrame = mouse.Hit
    if not targetCFrame then return end

    clickTeleportToken += 1
    local thisToken = clickTeleportToken
    local startedAt = os.clock()
    startTeleportChargeSound()
    local targetPosition = targetCFrame.Position
    local dots, ghostData, runner, runnerLight, pointLight, updateDirectionArrow =
        createClickTeleportIndicator(targetPosition, targetCFrame)

    clickTeleportHold = {
        token = thisToken,
        startedAt = startedAt,
        targetCFrame = targetCFrame
    }

    clickTeleportIndicatorConnection = RunService.RenderStepped:Connect(function()
        local hold = clickTeleportHold
        if not hold or hold.token ~= thisToken
            or not clickTeleportEnabled
            or thisToken ~= clickTeleportToken then
            cancelClickTeleportHold()
            return
        end

        local progress = math.clamp(
            (os.clock() - startedAt) / CLICK_TP_HOLD_DURATION,
            0,
            1
        )

        local currentCharacter = player.Character
        local currentRoot = currentCharacter and currentCharacter:FindFirstChild("HumanoidRootPart")
        if currentRoot and updateDirectionArrow then
            updateDirectionArrow(
                currentRoot.Position + Vector3.new(0, 1.25, 0),
                hold.targetCFrame.Position + Vector3.new(0, 1.25, 0)
            )
        end

        -- Courbe douce : l'animation accélère puis ralentit naturellement.
        local easedProgress = progress * progress * (3 - 2 * progress)
        local activeCount = math.floor(easedProgress * CLICK_TP_RING_SEGMENTS + 0.5)
        local pulse = 0.5 + 0.5 * math.sin(os.clock() * 13)

        for index, dot in ipairs(dots) do
            if dot and dot.Parent then
                if index <= activeCount then
                    local distanceFromTip = activeCount - index
                    local intensity = math.clamp(1 - distanceFromTip / 15, 0, 1)
                    dot.Color = CLICK_TP_TRACK_COLOR:Lerp(CLICK_TP_RING_COLOR, 0.55 + intensity * 0.45)
                    dot.Transparency = 0.04 + (1 - intensity) * 0.12
                else
                    dot.Color = CLICK_TP_TRACK_COLOR
                    dot.Transparency = 0.18
                end
            end
        end

        local angle = -math.pi / 2 + easedProgress * math.pi * 2
        if runner and runner.Parent then
            runner.Position = hold.targetCFrame.Position + Vector3.new(
                math.cos(angle) * CLICK_TP_RING_RADIUS,
                0.18 + pulse * 0.035,
                math.sin(angle) * CLICK_TP_RING_RADIUS
            )
            runnerLight.Brightness = 1.4 + pulse * 1.2
        end

        if pointLight and pointLight.Parent then
            pointLight.Brightness = 1.1 + pulse * 0.5
        end

        -- Tremblement de caméra progressif : le point de vue du joueur
        -- bouge comme si le caméraman tenait une caméra de plus en plus instable.
        -- L'effet est appliqué après la mise à jour normale de la caméra et
        -- disparaît dès que cette animation RenderStepped s'arrête.
        local camera = workspace.CurrentCamera
        if camera then
            local cameraRamp = easedProgress ^ 2.4
            local cameraFrequency = 12 + easedProgress * 18
            local cameraTime = os.clock() * cameraFrequency

            local cameraX = math.sin(cameraTime * 1.11) * 0.006 * cameraRamp
            local cameraY = math.cos(cameraTime * 1.43) * 0.004 * cameraRamp
            local cameraZ = math.sin(cameraTime * 1.29) * 0.003 * cameraRamp

            local cameraPitch = math.sin(cameraTime * 1.31) * 0.0022 * cameraRamp
            local cameraYaw = math.cos(cameraTime * 1.57) * 0.0028 * cameraRamp
            local cameraRoll = math.sin(cameraTime * 1.47) * 0.0035 * cameraRamp

            camera.CFrame = camera.CFrame
                * CFrame.new(cameraX, cameraY, cameraZ)
                * CFrame.Angles(cameraPitch, cameraYaw, cameraRoll)
        end

        -- Le spectre apparaît progressivement et flotte très légèrement.
        if ghostData and ghostData.model and ghostData.model.Parent then
            local ghostFade = 1 - easedProgress
            for _, entry in ipairs(ghostData.parts) do
                local part = entry.instance
                if part and part.Parent then
                    part.Transparency = math.clamp(
                        entry.originalTransparency + (0.62 - entry.originalTransparency) * ghostFade,
                        0,
                        0.95
                    )
                end
            end

            for _, entry in ipairs(ghostData.decals) do
                local decal = entry.instance
                if decal and decal.Parent then
                    decal.Transparency = math.clamp(
                        entry.originalTransparency + (0.92 - entry.originalTransparency) * ghostFade,
                        0,
                        1
                    )
                end
            end

            -- Le spectre conserve uniquement son léger flottement naturel.
            local naturalFloat = math.sin(os.clock() * 5) * 0.035
            ghostData.model:PivotTo(
                ghostData.baseCFrame * CFrame.new(0, naturalFloat, 0)
            )

            if ghostData.highlight and ghostData.highlight.Parent then
                ghostData.highlight.FillTransparency = 0.96 - easedProgress * 0.28
                ghostData.highlight.OutlineTransparency = 0.35 - easedProgress * 0.25
            end

            -- La lumière gagne légèrement en intensité pendant la montée en puissance.
            if runnerLight and runnerLight.Parent then
                runnerLight.Brightness = 1.4 + pulse * 1.2 + easedProgress * 0.45
            end
        end

        if progress < 1 then return end

        -- Le maintien a atteint 0,5 s : la téléportation est validée.
        clickTeleportHold = nil
        clearClickTeleportIndicator()

        local character = player.Character
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")

        stopTeleportChargeSound()

        if not rootPart or not humanoid or humanoid.Health <= 0 then
            return
        end

        suspendInvisibilityMovement("teleport")

        local destination = hold.targetCFrame.Position + Vector3.new(0, 3, 0)
        rootPart.CFrame = CFrame.new(destination) * rootPart.CFrame.Rotation
        playTeleportSound()
        cyberFeedback("teleport", "COORDONNÉES TRANSFÉRÉES", Color3.fromRGB(65, 255, 150), 0.14)

        task.defer(function()
            resumeInvisibilityMovement("teleport")
        end)
    end)
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        and clickTeleportHold then
        -- Relâcher avant la fin du cercle annule le TP.
        clickTeleportToken += 1
        cancelClickTeleportHold()
    end
end)

local teleportScroll = Instance.new("ScrollingFrame")
teleportScroll.Name = "TeleportScroll"
-- La liste conserve sa colonne et sa largeur, mais remonte pour
-- occuper l'espace libre sous la barre de titre.
local TELEPORT_SCROLL_TOP = 64
teleportScroll.Position = UDim2.fromOffset(RIGHT_X, TELEPORT_SCROLL_TOP)
teleportScroll.Size = UDim2.fromOffset(
    RIGHT_W,
    PANEL_HEIGHT - TELEPORT_SCROLL_TOP - OUTER_PADDING
)
teleportScroll.BackgroundColor3 = BUTTON
teleportScroll.BackgroundTransparency = 0.1
teleportScroll.ScrollBarThickness = 6
teleportScroll.ScrollBarImageColor3 = BORDER
teleportScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
teleportScroll.ZIndex = 7
teleportScroll.Parent = panel

local teleportScrollCorner = Instance.new("UICorner")
teleportScrollCorner.CornerRadius = UDim.new(0, 9)
teleportScrollCorner.Parent = teleportScroll

-- ESPACEMENT INTÉRIEUR DE LA LISTE
local teleportPadding = Instance.new("UIPadding")
teleportPadding.PaddingTop = UDim.new(0, 12)
teleportPadding.PaddingBottom = UDim.new(0, 12)
teleportPadding.PaddingLeft = UDim.new(0, 10)
teleportPadding.PaddingRight = UDim.new(0, 10)
teleportPadding.Parent = teleportScroll

local teleportLayout = Instance.new("UIListLayout")
teleportLayout.Padding = UDim.new(0, 10)
teleportLayout.SortOrder = Enum.SortOrder.LayoutOrder
teleportLayout.Parent = teleportScroll

local teleportEntries = {}

local BLUE = Color3.fromRGB(70, 130, 220)
local ORANGE = Color3.fromRGB(255, 165, 0)
local PURPLE = Color3.fromRGB(150, 60, 200)

local function brighten(color, amount)
    amount = amount or 0.25
    return Color3.new(
        math.min(1, color.R + amount),
        math.min(1, color.G + amount),
        math.min(1, color.B + amount)
    )
end

local function addHoverGlow(button)
    button.MouseEnter:Connect(function()
        if not button:GetAttribute("BaseColor") then
            button:SetAttribute("BaseColor", button.BackgroundColor3)
        end

        button.BackgroundColor3 = brighten(
            button:GetAttribute("BaseColor"),
            0.25
        )
    end)

    button.MouseLeave:Connect(function()
        local base = button:GetAttribute("BaseColor")
        if base then
            button.BackgroundColor3 = base
        end
    end)
end


-- ============================================================================
-- 13.1 | SOUS-FONCTION : SUIVI
-- ============================================================================

local followTarget = nil
local followConnection = nil

local function refreshFollowButtons()
    for _, entry in ipairs(teleportEntries) do
        if entry.followButton then
            local active = entry.player == followTarget
            local color = active and ORANGE or BLUE

            entry.followButton.Text = active and "👥" or "👤"
            entry.followButton.BackgroundColor3 = color
            entry.followButton:SetAttribute("BaseColor", color)
        end
    end
end

local function stopFollow()
    local wasActive = followTarget ~= nil
    followTarget = nil

    if followConnection then
        followConnection:Disconnect()
        followConnection = nil
    end

    refreshFollowButtons()
    if wasActive then
        cyberFeedback("followOff", "SUIVI INTERROMPU", Color3.fromRGB(80, 175, 255), 0.16)
    end
end

local function startFollow(targetPlayer)
    followTarget = targetPlayer

    if followConnection then
        followConnection:Disconnect()
    end

    followConnection = RunService.RenderStepped:Connect(function()
        if not followTarget then
            stopFollow()
            return
        end

        local character = player.Character
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")

        local targetCharacter = followTarget.Character
        local targetRoot = targetCharacter
            and targetCharacter:FindFirstChild("HumanoidRootPart")
        local targetHumanoid = targetCharacter
            and targetCharacter:FindFirstChildOfClass("Humanoid")

        if rootPart and targetRoot and targetHumanoid
            and targetHumanoid.Health > 0 then
            rootPart.CFrame = targetRoot.CFrame
        else
            stopFollow()
        end
    end)

    refreshFollowButtons()
    cyberFeedback("followOn", "SUIVI : " .. targetPlayer.DisplayName, Color3.fromRGB(80, 175, 255), 0.16)
end

local function toggleFollow(targetPlayer)
    if followTarget == targetPlayer then
        stopFollow()
    else
        startFollow(targetPlayer)
    end
end


-- ============================================================================
-- 13.2 | SOUS-FONCTION : TRAJECTOIRE STALK
-- ============================================================================


local stalkPathFolder = Instance.new("Folder")
stalkPathFolder.Name = "StalkPath"
stalkPathFolder.Parent = Workspace

local stalkPathParts = {}

local PATH_COLOR = Color3.fromRGB(150, 60, 200)
local DASH_LENGTH = 1.8
local DASH_GAP = 1.2
local DASH_SPACING = DASH_LENGTH + DASH_GAP
local MAX_DASHES = 150

local PATH_SPEED = 5 -- Vitesse de défilement
local PATH_THICKNESS = 0.12

local function clearStalkPath()
    for _, part in ipairs(stalkPathParts) do
        part:Destroy()
    end
    table.clear(stalkPathParts)
end

local function createStalkDash()
    local dash = Instance.new("Part")
    dash.Name = "StalkDash"
    dash.Anchored = true
    dash.CanCollide = false
    dash.CanTouch = false
    dash.CanQuery = false
    dash.CastShadow = false
    dash.Material = Enum.Material.Neon
    dash.Color = PATH_COLOR
    dash.Size = Vector3.new(PATH_THICKNESS, PATH_THICKNESS, DASH_LENGTH)
    dash.Parent = stalkPathFolder

    table.insert(stalkPathParts, dash)
    return dash
end

local function updateStalkPath(origin, destination)
    local direction = destination - origin
    local distance = direction.Magnitude

    if distance < 0.2 then
        clearStalkPath()
        return
    end

    local unitDirection = direction.Unit
    local dashCount = math.min(
        math.ceil(distance / DASH_SPACING) + 1,
        MAX_DASHES
    )

    for index = #stalkPathParts + 1, dashCount do
        createStalkDash()
    end

    -- Décalage animé des pointillés
    local animationOffset = (os.clock() * PATH_SPEED) % DASH_SPACING

    for index, dash in ipairs(stalkPathParts) do
        if index <= dashCount then
            local offset = (index - 1) * DASH_SPACING + animationOffset

            -- Rebouclage des segments sur toute la ligne
            offset = offset % (dashCount * DASH_SPACING)

            if offset < distance then
                local length = math.min(DASH_LENGTH, distance - offset)

                local position = origin + unitDirection * (offset + length / 2)

                dash.Size = Vector3.new(
                    PATH_THICKNESS,
                    PATH_THICKNESS,
                    length
                )

                dash.CFrame = CFrame.lookAt(
                    position,
                    position + unitDirection
                )

                dash.Transparency = 0
            else
                dash.Transparency = 1
            end
        else
            dash.Transparency = 1
        end
    end
end


-- ============================================================================
-- 13.3 | SOUS-FONCTION : STALK
-- ============================================================================

local stalkTarget = nil
local stalkConnection = nil
local stalkHumanoid = nil
local stalkCameraOnly = false
local stalkCamera = nil
local stalkSavedCameraType = nil
local stalkSavedCameraSubject = nil
local stalkSavedCameraCFrame = nil
local stalkCameraRelativeCFrame = nil

local function refreshStalkButtons()
    for _, entry in ipairs(teleportEntries) do
        if entry.stalkButton then
            local active = entry.player == stalkTarget
            local color = active and ORANGE or PURPLE

            entry.stalkButton.Text = active and "🚶" or "🧍"
            entry.stalkButton.BackgroundColor3 = color
            entry.stalkButton:SetAttribute("BaseColor", color)
        end
    end
end

local function stopStalk()
    local wasActive = stalkTarget ~= nil
    stalkTarget = nil

    if stalkCameraOnly then
        local camera = Workspace.CurrentCamera

        if camera then
            camera.CameraType = stalkSavedCameraType or Enum.CameraType.Custom

            if stalkSavedCameraSubject then
                camera.CameraSubject = stalkSavedCameraSubject
            end

            if stalkSavedCameraCFrame then
                camera.CFrame = stalkSavedCameraCFrame
            end
        end
    end

    stalkCameraOnly = false
    stalkCamera = nil
    stalkSavedCameraType = nil
    stalkSavedCameraSubject = nil
    stalkSavedCameraCFrame = nil
    stalkCameraRelativeCFrame = nil

    resumeInvisibilityMovement("stalk")
    refreshStalkButtons()
    clearStalkPath()

    if stalkConnection then
        stalkConnection:Disconnect()
        stalkConnection = nil
    end

    if stalkHumanoid and stalkHumanoid.Parent then
        pcall(function()
            local character = stalkHumanoid.Parent
            local root = character:FindFirstChild("HumanoidRootPart")

            if root then
                stalkHumanoid:MoveTo(root.Position)
            end

            stalkHumanoid.WalkSpeed = walkSpeed
            stalkHumanoid:ChangeState(Enum.HumanoidStateType.Idle)
        end)
    end

    stalkHumanoid = nil
    if wasActive then
        cyberFeedback("stalkOff", "TRAQUE INTERROMPUE", Color3.fromRGB(195, 95, 255), 0.16)
    end
end

local function startStalk(targetPlayer)
    stopStalk()

    stalkTarget = targetPlayer
    stalkCameraOnly = invisibilityEnabled
    cyberFeedback("stalkOn", "TRAJECTOIRE DE TRAQUE", Color3.fromRGB(195, 95, 255), 0.18)

    if stalkCameraOnly then
        local camera = Workspace.CurrentCamera
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")

        if camera and root then
            stalkCamera = camera
            stalkSavedCameraType = camera.CameraType
            stalkSavedCameraSubject = camera.CameraSubject
            stalkSavedCameraCFrame = camera.CFrame

            local referenceRootCFrame =
                invisibilityDisplacementActive and invisibilityOriginalCFrame
                or root.CFrame

            stalkCameraRelativeCFrame =
                referenceRootCFrame:ToObjectSpace(camera.CFrame)

            camera.CameraType = Enum.CameraType.Scriptable
        else
            stalkCameraOnly = false
            suspendInvisibilityMovement("stalk")
        end
    else
        suspendInvisibilityMovement("stalk")
    end

    refreshStalkButtons()

    local STOP_DIST = 3

    stalkConnection = RunService.Heartbeat:Connect(function()
        if not stalkTarget then
            stopStalk()
            return
        end

        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")

        if not root or not humanoid or humanoid.Health <= 0 then
            stopStalk()
            return
        end

        local targetCharacter = stalkTarget.Character
        local targetRoot = targetCharacter
            and targetCharacter:FindFirstChild("HumanoidRootPart")
        local targetHumanoid = targetCharacter
            and targetCharacter:FindFirstChildOfClass("Humanoid")

        if not targetRoot or not targetHumanoid
            or targetHumanoid.Health <= 0 then
            stopStalk()
            return
        end

        stalkHumanoid = humanoid
        humanoid.WalkSpeed = walkSpeed

        local forward = Vector3.new(
            targetRoot.CFrame.LookVector.X,
            0,
            targetRoot.CFrame.LookVector.Z
        )

        if forward.Magnitude < 0.01 then
            forward = Vector3.new(0, 0, -1)
        end

        forward = forward.Unit

        if stalkCameraOnly then
            local camera = Workspace.CurrentCamera
            local referenceY = root.Position.Y

            if invisibilityDisplacementActive and invisibilityOriginalCFrame then
                referenceY = invisibilityOriginalCFrame.Position.Y
            end

            local virtualPosition = targetRoot.Position - forward * STOP_DIST

            virtualPosition = Vector3.new(
                virtualPosition.X,
                referenceY,
                virtualPosition.Z
            )

            local virtualRootCFrame = CFrame.lookAt(
                virtualPosition,
                targetRoot.Position
            )

            if camera and stalkCameraRelativeCFrame then
                camera.CameraType = Enum.CameraType.Scriptable
                camera.CFrame = virtualRootCFrame * stalkCameraRelativeCFrame
            end

            updateStalkPath(
                virtualPosition,
                targetRoot.Position
            )

            return
        end

        updateStalkPath(
            root.Position,
            targetRoot.Position
        )

        local right = Vector3.new(
            targetRoot.CFrame.RightVector.X,
            0,
            targetRoot.CFrame.RightVector.Z
        ).Unit

        local relative = root.Position - targetRoot.Position
        local relY = relative:Dot(right)

        local stopPoint = targetRoot.Position - forward * STOP_DIST

        local lateralGoal = root.Position - right * relY
        lateralGoal = Vector3.new(
            lateralGoal.X,
            root.Position.Y,
            lateralGoal.Z
        )

        local toPoint = stopPoint - root.Position
        toPoint = Vector3.new(toPoint.X, 0, toPoint.Z)

        if toPoint.Magnitude < STOP_DIST * 0.85
            and math.abs(relY) < 0.5 then

            local toTarget = targetRoot.Position - root.Position
            toTarget = Vector3.new(toTarget.X, 0, toTarget.Z)

            if toTarget.Magnitude > 0.1 then
                root.CFrame = CFrame.lookAt(
                    root.Position,
                    root.Position + toTarget.Unit
                )
            end
        else
            humanoid:MoveTo(lateralGoal)
            humanoid:MoveTo(stopPoint)
        end
    end)
end

local function toggleStalk(targetPlayer)
    if stalkTarget == targetPlayer then
        stopStalk()
    else
        startStalk(targetPlayer)
    end
end


-- ============================================================================
-- 13.4 | SOUS-FONCTION : SPECTATE
-- ============================================================================

local spyTarget = nil
local spyTargetAddedConnection = nil
local spyDeathConnection = nil
local spySavedCameraType = nil

local function refreshSpyButtons()
    for _, entry in ipairs(teleportEntries) do
        if entry.spyButton then
            local active = entry.player == spyTarget
            local color = active and GREEN or ORANGE

            entry.spyButton.Text = active and "👁️" or "🕵️"
            entry.spyButton.BackgroundColor3 = color
            entry.spyButton:SetAttribute("BaseColor", color)
        end
    end
end

local function restorePlayerCamera()
    local camera = workspace.CurrentCamera
    if not camera then return end

    local character = player.Character
    local humanoid = character
        and character:FindFirstChildOfClass("Humanoid")

    camera.CameraType = spySavedCameraType or Enum.CameraType.Custom
    if humanoid then
        camera.CameraSubject = humanoid
    end
end

local function stopSpy()
    local wasActive = spyTarget ~= nil
    spyTarget = nil

    if spyTargetAddedConnection then
        spyTargetAddedConnection:Disconnect()
        spyTargetAddedConnection = nil
    end

    if spyDeathConnection then
        spyDeathConnection:Disconnect()
        spyDeathConnection = nil
    end

    restorePlayerCamera()
    spySavedCameraType = nil
    refreshSpyButtons()
    if wasActive then
        cyberFeedback("spectateOff", "OBSERVATION TERMINÉE", Color3.fromRGB(255, 170, 80), 0.16)
    end
end

local function setSpySubject(targetPlayer, character)
    if spyTarget ~= targetPlayer then return end

    local humanoid = character
        and character:FindFirstChildOfClass("Humanoid")

    if not humanoid or humanoid.Health <= 0 then
        stopSpy()
        return
    end

    local camera = workspace.CurrentCamera
    if not camera then return end

    if spyDeathConnection then
        spyDeathConnection:Disconnect()
        spyDeathConnection = nil
    end

    camera.CameraType = Enum.CameraType.Custom
    camera.CameraSubject = humanoid

    spyDeathConnection = humanoid.Died:Connect(function()
        if spyTarget == targetPlayer then
            stopSpy()
        end
    end)
end

local function startSpy(targetPlayer)
    local character = targetPlayer.Character
    local humanoid = character
        and character:FindFirstChildOfClass("Humanoid")

    if not humanoid or humanoid.Health <= 0 then
        warn("SPY: le personnage de " .. targetPlayer.Name .. " n'est pas disponible.")
        return
    end

    if spyTarget then
        stopSpy()
    end

    local camera = workspace.CurrentCamera
    if not camera then return end

    spySavedCameraType = camera.CameraType
    spyTarget = targetPlayer

    setSpySubject(targetPlayer, character)

    spyTargetAddedConnection = targetPlayer.CharacterAdded:Connect(function(newCharacter)
        task.spawn(function()
            local newHumanoid = newCharacter:WaitForChild("Humanoid", 10)
            if spyTarget == targetPlayer then
                setSpySubject(targetPlayer, newCharacter)
            end
        end)
    end)

    refreshSpyButtons()
    cyberFeedback("spectateOn", "OBSERVATION : " .. targetPlayer.DisplayName, Color3.fromRGB(255, 170, 80), 0.18)
end

local function toggleSpy(targetPlayer)
    if spyTarget == targetPlayer then
        stopSpy()
    else
        startSpy(targetPlayer)
    end
end


-- ============================================================================
-- 13.5 | SOUS-FONCTION : TRI ET ACTUALISATION DES JOUEURS
-- ============================================================================

local function sortTeleportButtons()
    table.sort(teleportEntries, function(a, b)
        return a.player.Name:lower() < b.player.Name:lower()
    end)

    for index, entry in ipairs(teleportEntries) do
        entry.card.LayoutOrder = index
    end

    teleportScroll.CanvasSize = UDim2.new(
        0, 0, 0,
        teleportLayout.AbsoluteContentSize.Y + 24
    )
end

-- TÉLÉPORTATION INDIVIDUELLE
local function teleportTo(targetPlayer)
    stopStalk()

    local character = player.Character
    local targetCharacter = targetPlayer.Character

    local rootPart = character
        and character:FindFirstChild("HumanoidRootPart")

    local targetRoot = targetCharacter
        and targetCharacter:FindFirstChild("HumanoidRootPart")

    if rootPart and targetRoot then
        suspendInvisibilityMovement("teleport")
        rootPart.CFrame = targetRoot.CFrame * CFrame.new(0, 3, 0)
        playTeleportSound()
        cyberFeedback("teleport", "TRANSFERT DE POSITION", Color3.fromRGB(65, 255, 150), 0.14)

        -- Laisse le CFrame du TP être pris en compte avant de reprendre
        -- le déplacement temporaire lié à l'invisibilité.
        task.spawn(function()
            RunService.Heartbeat:Wait()
            resumeInvisibilityMovement("teleport")
        end)
    end
end


-- CRÉATION DES ENTRÉES
local function killTarget(targetPlayer)
    if not targetPlayer or targetPlayer == player then
        warn("[KILL] Cible invalide")
        return
    end

    if targetPlayer.Parent ~= Players then
        warn("[KILL] Joueur introuvable")
        return
    end

    local character = targetPlayer.Character
    if not character then
        warn("[KILL] Personnage indisponible")
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local rootPart = character:FindFirstChild("HumanoidRootPart")

    if not humanoid or not rootPart or humanoid.Health <= 0 then
        warn("[KILL] Personnage invalide")
        return
    end

    print("[KILL] Cible sélectionnée :", targetPlayer.Name)
    print("[KILL] UserId :", targetPlayer.UserId)
    print("[KILL] Humanoid :", humanoid)
    print("[KILL] RootPart :", rootPart)

    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "KILL",
        Text = "Cible validée : " .. targetPlayer.Name,
        Duration = 3
    })
end

local function stopFling()
    flingStopRequested = true
    flingActiveTarget = nil
end

local function getKillButton(targetPlayer)
    for _, entry in ipairs(teleportEntries) do
        if entry.player == targetPlayer then
            return entry.killButton
        end
    end
    return nil
end

local function setKillButtonState(targetPlayer, active)
    local button = getKillButton(targetPlayer)
    if not button then return end
    local color = active and FLING_BUTTON_ON or FLING_BUTTON_OFF
    button.BackgroundColor3 = color
    button:SetAttribute("BaseColor", color)
end

local function stopFling()
    flingStopRequested = true
    flingActiveTarget = nil

    if flingConnection then
        flingConnection:Disconnect()
        flingConnection = nil
    end

    if flingVelocity then
        flingVelocity:Destroy()
        flingVelocity = nil
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if humanoid and humanoid.Parent then
        humanoid.PlatformStand = false
        humanoid.AutoRotate = true
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end

    if root and root.Parent then
        root.Velocity = Vector3.zero
        root.RotVelocity = Vector3.zero
    end
end

local function startFling(targetPlayer)
    if not targetPlayer or targetPlayer == player or targetPlayer.Parent ~= Players then
        warn("FLING", "Cible invalide.")
        return
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local targetCharacter = targetPlayer.Character
    local targetHumanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")
    local targetRoot = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
    local targetHead = targetCharacter and targetCharacter:FindFirstChild("Head")

    if not character or not humanoid or not root or not targetRoot or not targetHumanoid then
        warn("FLING", "Personnage ou cible indisponible.")
        return
    end
    if targetHumanoid.Health <= 0 then
        warn("FLING", "La cible est déjà morte.")
        return
    end

    if flingConnection then
        flingConnection:Disconnect()
        flingConnection = nil
    end
    if flingVelocity then
        flingVelocity:Destroy()
        flingVelocity = nil
    end

    flingActiveTarget = targetPlayer
    flingStopRequested = false

    local oldPos = root.CFrame

    humanoid.PlatformStand = true
    humanoid.AutoRotate = false

    local bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.Name = "FlingVelocity"
    bodyVelocity.Parent = root
    bodyVelocity.Velocity = Vector3.new(9e8, 9e8, 9e8)
    bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    flingVelocity = bodyVelocity

    local function setCFrame(cf)
        root.CFrame = cf
        pcall(function()
            character:SetPrimaryPartCFrame(cf)
        end)
    end

    local function flingAt(basePart, offset, angles)
        if flingStopRequested then return end
        local cf = CFrame.new(basePart.Position) * offset * angles
        setCFrame(cf)
        root.Velocity = Vector3.new(9e7, 9e8, 9e7)
        root.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
    end

    local function runFlingSequence(basePart)
        local angle = 0

        repeat
            if flingStopRequested or not basePart or not basePart.Parent then break end
            if not targetRoot or not targetRoot.Parent then break end
            if targetHumanoid.Health <= 0 or targetPlayer.Parent ~= Players then break end

            if basePart.Velocity.Magnitude < 500 then
                angle = angle + 100

                flingAt(basePart, CFrame.new(0, 1.5, 0), CFrame.Angles(math.rad(angle), 0, 0))
                task.wait(0.01)

                flingAt(basePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(angle), 0, 0))
                task.wait(0.01)

                flingAt(basePart, CFrame.new(2.25, 1.5, -2.25), CFrame.Angles(math.rad(angle), 0, 0))
                task.wait(0.01)

                flingAt(basePart, CFrame.new(-2.25, -1.5, 2.25), CFrame.Angles(math.rad(angle), 0, 0))
                task.wait(0.01)

                flingAt(basePart, CFrame.new(0, 1.5, 0) + targetHumanoid.MoveDirection, CFrame.Angles(math.rad(angle), 0, 0))
                task.wait(0.01)

                flingAt(basePart, CFrame.new(0, -1.5, 0) + targetHumanoid.MoveDirection, CFrame.Angles(math.rad(angle), 0, 0))
                task.wait(0.01)
            else
                local speed = targetRoot.Velocity.Magnitude

                flingAt(basePart, CFrame.new(0, 1.5, targetHumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
                task.wait(0.01)

                flingAt(basePart, CFrame.new(0, -1.5, -targetHumanoid.WalkSpeed), CFrame.Angles(0, 0, 0))
                task.wait(0.01)

                flingAt(basePart, CFrame.new(0, 1.5, speed / 1.25), CFrame.Angles(math.rad(90), 0, 0))
                task.wait(0.01)

                flingAt(basePart, CFrame.new(0, -1.5, -speed / 1.25), CFrame.Angles(0, 0, 0))
                task.wait(0.01)

                flingAt(basePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(-90), 0, 0))
                task.wait(0.01)
            end
        until flingStopRequested
            or targetHumanoid.Health <= 0
            or targetPlayer.Parent ~= Players
            or targetCharacter ~= targetPlayer.Character
    end

    task.spawn(function()
        local previousFPDH = workspace.FallenPartsDestroyHeight
        pcall(function()
            workspace.FallenPartsDestroyHeight = 0 / 0
        end)

        local basePart = targetHead
        if targetRoot and targetHead
            and (targetRoot.CFrame.Position - targetHead.CFrame.Position).Magnitude <= 5 then
            basePart = targetRoot
        end
        if not basePart then basePart = targetRoot end

        if basePart then
            runFlingSequence(basePart)
        end

        if bodyVelocity then bodyVelocity:Destroy() end
        flingVelocity = nil

        pcall(function()
            workspace.FallenPartsDestroyHeight = previousFPDH
        end)

        local restoreDeadline = tick() + 2
        repeat
            if not root or not root.Parent then break end
            setCFrame(oldPos * CFrame.new(0, 0.5, 0))
            humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)

            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.Velocity = Vector3.zero
                    part.RotVelocity = Vector3.zero
                end
            end
            task.wait(0.01)
        until (root.Position - oldPos.Position).Magnitude < 25
            or flingStopRequested
            or tick() > restoreDeadline

        humanoid.PlatformStand = false
        humanoid.AutoRotate = true
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)

        flingActiveTarget = nil
        flingStopRequested = false
        setKillButtonState(targetPlayer, false)
    end)
end

local function toggleFling(targetPlayer)
    -- Deuxième clic : désactivation immédiate
    if flingActiveTarget == targetPlayer and not flingStopRequested then
        stopFling()
        setKillButtonState(targetPlayer, false)
        cyberFeedback("targetAction", "FLING ARRÊTÉ : " .. targetPlayer.DisplayName, Color3.fromRGB(255, 75, 100), 0.18)
        return
    end

    -- Un autre joueur est déjà en cours de fling : on le coupe
    if flingActiveTarget and flingActiveTarget ~= targetPlayer then
        local previous = flingActiveTarget
        stopFling()
        setKillButtonState(previous, false)
        task.wait(0.05)
    end

    setKillButtonState(targetPlayer, true)
    cyberFeedback("targetAction", "FLING ACTIVÉ : " .. targetPlayer.DisplayName, Color3.fromRGB(255, 75, 100), 0.18)
    startFling(targetPlayer)
end

local SkidFling = function(targetPlayer)
    toggleFling(targetPlayer)
end

local function createPlayerRow(targetPlayer)
    if targetPlayer == player then return end

    for _, entry in ipairs(teleportEntries) do
        if entry.player == targetPlayer then return end
    end

    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 65)
    card.BackgroundColor3 = BUTTON
    card.BackgroundTransparency = 0.1
    card.ZIndex = 9
    card.Parent = teleportScroll

    local cardCorner = Instance.new("UICorner")
    cardCorner.CornerRadius = UDim.new(0, 9)
    cardCorner.Parent = card

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, -20, 0, 22)
    nameLabel.Position = UDim2.new(0, 10, 0, 3)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = targetPlayer.Name
    nameLabel.TextColor3 = WHITE
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextSize = 13
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
    nameLabel.ZIndex = 10
    nameLabel.Parent = card

    local buttonHeight = 25
    local buttonY = 33

    local function createActionButton(name, text, index, color)
        local button = Instance.new("TextButton")

        -- Chaque bouton occupe 20 % de la largeur,
        -- avec 6 px de marge pour créer un espacement régulier.
        button.Size = UDim2.new(0.2, -6, 0, buttonHeight)
        button.Position = UDim2.new(index * 0.2, 0, 0, buttonY)

        button.Name = name
        button.BackgroundColor3 = color
        button:SetAttribute("BaseColor", color)
        button.Text = text
        button.TextColor3 = WHITE
        button.Font = Enum.Font.GothamBold
        button.TextSize = 15
        button.AutoButtonColor = true
        button.ZIndex = 10
        button.Parent = card

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 9)
        corner.Parent = button

        local stroke = Instance.new("UIStroke")
        stroke.Color = BORDER
        stroke.Thickness = 1
        stroke.Transparency = 0.65
        stroke.Parent = button

        addHoverGlow(button)
        attachCyberButtonFeedback(button)

        return button
    end

    local tpBtn = createActionButton("TPButton", "✨", 0, GREEN)
    local followBtn = createActionButton("FollowButton", "👤", 1, BLUE)
    local stalkBtn = createActionButton("StalkButton", "🧍", 2, PURPLE)
    local spyBtn = createActionButton("SpyButton", "🕵️", 3, ORANGE)
    local killBtn = createActionButton("KillButton", "🗡️", 4, RED)

    tpBtn.MouseButton1Click:Connect(function()
        teleportTo(targetPlayer)
    end)

    followBtn.MouseButton1Click:Connect(function()
        toggleFollow(targetPlayer)
    end)

    stalkBtn.MouseButton1Click:Connect(function()
        toggleStalk(targetPlayer)
    end)

    spyBtn.MouseButton1Click:Connect(function()
        toggleSpy(targetPlayer)
    end)

    killBtn.MouseButton1Click:Connect(function()
        SkidFling(targetPlayer)
    end)

    table.insert(teleportEntries, {
        player = targetPlayer,
        card = card,
        name = nameLabel,
        tpButton = tpBtn,
        followButton = followBtn,
        stalkButton = stalkBtn,
        spyButton = spyBtn,
        killButton = killBtn
    })

    sortTeleportButtons()
    refreshFollowButtons()
    refreshStalkButtons()
    refreshSpyButtons()
end

local function removeTeleportRow(targetPlayer)
    if flingActiveTarget == targetPlayer then
        stopFling()
    end

    if spyTarget == targetPlayer then
        stopSpy()
    end

    if followTarget == targetPlayer then
        stopFollow()
    end

    if stalkTarget == targetPlayer then
        stopStalk()
    end

    for i, entry in ipairs(teleportEntries) do
        if entry.player == targetPlayer then
            entry.card:Destroy()
            table.remove(teleportEntries, i)
            break
        end
    end

    sortTeleportButtons()
end

-- SYNCHRONISATION DE LA LISTE DES JOUEURS
local function syncTeleportPlayerList()
    local currentPlayers = {}

    for _, targetPlayer in ipairs(Players:GetPlayers()) do
        currentPlayers[targetPlayer] = true
        createPlayerRow(targetPlayer)
    end

    for i = #teleportEntries, 1, -1 do
        local entry = teleportEntries[i]

        if not currentPlayers[entry.player] then
            removeTeleportRow(entry.player)
        end
    end

    sortTeleportButtons()
end

-- INITIALISATION DE LA LISTE
for _, targetPlayer in ipairs(Players:GetPlayers()) do
    createPlayerRow(targetPlayer)
end

Players.PlayerAdded:Connect(createPlayerRow)
Players.PlayerRemoving:Connect(removeTeleportRow)


-- ============================================================================
-- 14 | COMPORTEMENT DU MENU
-- ============================================================================

local menuTween
local menuTweenInfo = TweenInfo.new(
    0.3,
    Enum.EasingStyle.Quart,
    Enum.EasingDirection.Out
)

local function openMenu()
    if menuOpen then return end

    menuOpen = true
    draggingMenu = false

    if menuTween then
        menuTween:Cancel()
    end

    panel.Visible = true
    panel.Position = UDim2.fromScale(0.5, 0.5)
    panel.Size = UDim2.fromOffset(PANEL_WIDTH, 0)

    menuTween = TweenService:Create(
        panel,
        menuTweenInfo,
        {
            Size = UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT)
        }
    )

    menuTween:Play()
    cyberFeedback("menuOpen", "INTERFACE CONNECTÉE", Color3.fromRGB(0, 235, 210), 0.16)
end

local function closeMenu()
    if not menuOpen then return end

    menuOpen = false
    draggingMenu = false

    if menuTween then
        menuTween:Cancel()
    end

    menuTween = TweenService:Create(
        panel,
        menuTweenInfo,
        {
            Size = UDim2.fromOffset(PANEL_WIDTH, 0)
        }
    )

    menuTween:Play()
    cyberFeedback("menuClose", "INTERFACE EN VEILLE", Color3.fromRGB(0, 235, 210), 0.14)

    menuTween.Completed:Once(function()
        if not menuOpen then
            panel.Visible = false
        end
    end)
end

local function showKeyNotice(message)
    local character = player.Character
    local head = character:FindFirstChild("Head")
    if not head then return end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "KeyNotice"
    billboard.Adornee = head
    billboard.Size = UDim2.fromOffset(220, 35)
    billboard.StudsOffset = Vector3.new(0, 3.2, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = player:WaitForChild("PlayerGui")

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = message
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0.3
    label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    label.Parent = billboard

    task.delay(0.35, function()
        if not billboard.Parent then return end

        local fade = TweenService:Create(
            label,
            TweenInfo.new(0.25, Enum.EasingStyle.Quad),
            {
                TextTransparency = 1,
                TextStrokeTransparency = 1
            }
        )

        fade:Play()
        fade.Completed:Wait()
        billboard:Destroy()
    end)
end


-- ============================================================================
-- 15 | GESTION DES ENTRÉES ET RACCOURCIS
-- ============================================================================


local function showRobloxNotification(title, enabled)
    StarterGui:SetCore("SendNotification", {
        Title = title,
        Text = title .. " : " .. (enabled and "ON" or "OFF"),
        Duration = 3
    })
end


-- ============================================================================
-- 16 | FONCTIONNALITÉ : RADAR
-- ============================================================================


local function createRadar()
    radarGui = Instance.new("ScreenGui")
    radarGui.Name = "RadarGUI"
    radarGui.ResetOnSpawn = false
    radarGui.IgnoreGuiInset = true
    radarGui.DisplayOrder = 999
    radarGui.Parent = playerGui

    local radar = Instance.new("Frame")
    radar.Name = "Radar"
    radar.Size = UDim2.fromOffset(220, 220)
    radar.Position = UDim2.new(1, -24, 0, 24)
    radar.AnchorPoint = Vector2.new(1, 0)
    radar.BackgroundColor3 = Color3.fromRGB(5, 14, 19)
    radar.BackgroundTransparency = 0.08
    radar.BorderSizePixel = 0
    radar.ClipsDescendants = true
    radar.Parent = radarGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = radar

    local border = Instance.new("UIStroke")
    border.Name = "RadarBorder"
    border.Thickness = 2
    border.Color = Color3.fromRGB(40, 220, 180)
    border.Transparency = 0.08
    border.Parent = radar

    -- Cercles concentriques, tous centrés sur le même point.
    for _, diameter in ipairs({72, 140, 202}) do
        local ring = Instance.new("Frame")
        ring.Name = "RangeRing"
        ring.Size = UDim2.fromOffset(diameter, diameter)
        ring.AnchorPoint = Vector2.new(0.5, 0.5)
        ring.Position = UDim2.fromScale(0.5, 0.5)
        ring.BackgroundTransparency = 1
        ring.BorderSizePixel = 0
        ring.Parent = radar

        local ringCorner = Instance.new("UICorner")
        ringCorner.CornerRadius = UDim.new(1, 0)
        ringCorner.Parent = ring

        local ringStroke = Instance.new("UIStroke")
        ringStroke.Color = Color3.fromRGB(35, 115, 112)
        ringStroke.Thickness = 1
        ringStroke.Transparency = 0.42
        ringStroke.Parent = ring
    end

    -- Axes X/Y centrés exactement sur le centre du radar.
    local verticalAxis = Instance.new("Frame")
    verticalAxis.Name = "VerticalAxis"
    verticalAxis.AnchorPoint = Vector2.new(0.5, 0.5)
    verticalAxis.Position = UDim2.fromScale(0.5, 0.5)
    verticalAxis.Size = UDim2.new(0, 1, 0.88, 0)
    verticalAxis.BackgroundColor3 = Color3.fromRGB(45, 130, 125)
    verticalAxis.BackgroundTransparency = 0.45
    verticalAxis.BorderSizePixel = 0
    verticalAxis.Parent = radar

    local horizontalAxis = Instance.new("Frame")
    horizontalAxis.Name = "HorizontalAxis"
    horizontalAxis.AnchorPoint = Vector2.new(0.5, 0.5)
    horizontalAxis.Position = UDim2.fromScale(0.5, 0.5)
    horizontalAxis.Size = UDim2.new(0.88, 0, 0, 1)
    horizontalAxis.BackgroundColor3 = Color3.fromRGB(45, 130, 125)
    horizontalAxis.BackgroundTransparency = 0.45
    horizontalAxis.BorderSizePixel = 0
    horizontalAxis.Parent = radar

    -- Pivot de balayage : il occupe exactement le radar et tourne
    -- autour de son centre géométrique. La ligne est un enfant du pivot.
    local sweep = Instance.new("Frame")
    sweep.Name = "SweepPivot"
    sweep.AnchorPoint = Vector2.new(0.5, 0.5)
    sweep.Position = UDim2.fromScale(0.5, 0.5)
    sweep.Size = UDim2.fromScale(1, 1)
    sweep.BackgroundTransparency = 1
    sweep.BorderSizePixel = 0
    sweep.ZIndex = 3
    sweep.Parent = radar

    local sweepLine = Instance.new("Frame")
    sweepLine.Name = "SweepLine"
    sweepLine.AnchorPoint = Vector2.new(0.5, 1)
    sweepLine.Position = UDim2.fromScale(0.5, 0.5)
    sweepLine.Size = UDim2.new(0, 2, 0.5, -5)
    sweepLine.BackgroundColor3 = Color3.fromRGB(0, 255, 210)
    sweepLine.BackgroundTransparency = 0.12
    sweepLine.BorderSizePixel = 0
    sweepLine.ZIndex = 3
    sweepLine.Parent = sweep

    -- Indicateur fixe en haut : le haut du radar représente la direction caméra.
    local heading = Instance.new("TextLabel")
    heading.Name = "HeadingIndicator"
    heading.AnchorPoint = Vector2.new(0.5, 0)
    heading.Position = UDim2.new(0.5, 0, 0, 5)
    heading.Size = UDim2.fromOffset(24, 18)
    heading.BackgroundTransparency = 1
    heading.Text = "▲"
    heading.TextColor3 = Color3.fromRGB(100, 255, 210)
    heading.TextSize = 15
    heading.Font = Enum.Font.GothamBlack
    heading.Parent = radar

    local center = Instance.new("Frame")
    center.Name = "PlayerCenter"
    center.Size = UDim2.fromOffset(9, 9)
    center.AnchorPoint = Vector2.new(0.5, 0.5)
    center.Position = UDim2.fromScale(0.5, 0.5)
    center.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    center.BorderSizePixel = 0
    center.ZIndex = 5
    center.Parent = radar

    local centerCorner = Instance.new("UICorner")
    centerCorner.CornerRadius = UDim.new(1, 0)
    centerCorner.Parent = center

    local centerStroke = Instance.new("UIStroke")
    centerStroke.Color = Color3.fromRGB(0, 0, 0)
    centerStroke.Thickness = 1
    centerStroke.Parent = center

    local title = Instance.new("TextLabel")
    title.Name = "RadarStatus"
    title.Size = UDim2.fromOffset(220, 20)
    title.Position = UDim2.new(1, -24, 0, 250)
    title.AnchorPoint = Vector2.new(1, 0)
    title.BackgroundTransparency = 1
    title.Text = "RADAR  •  SCAN"
    title.TextColor3 = Color3.fromRGB(70, 235, 190)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Center
    title.Parent = radarGui

    local subtitle = Instance.new("TextLabel")
    subtitle.Name = "RadarDirection"
    subtitle.Size = UDim2.fromOffset(220, 16)
    subtitle.Position = UDim2.new(1, -24, 0, 270)
    subtitle.AnchorPoint = Vector2.new(1, 0)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = "HAUT = DIRECTION DU REGARD"
    subtitle.TextColor3 = Color3.fromRGB(145, 165, 170)
    subtitle.Font = Enum.Font.Gotham
    subtitle.TextSize = 9
    subtitle.Parent = radarGui

    return radar, border, sweep, title
end

local function getRadarMarker(root, radar, name, isPlayer)
    local marker = radarDots[root]
    if marker and marker.frame and marker.frame.Parent then
        marker.label.Text = name
        marker.frame.BackgroundColor3 = isPlayer
            and Color3.fromRGB(255, 75, 95)
            or Color3.fromRGB(255, 190, 75)
        return marker
    end

    local frame = Instance.new("Frame")
    frame.Name = "TargetMarker"
    frame.Size = UDim2.fromOffset(8, 8)
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.BackgroundColor3 = isPlayer
        and Color3.fromRGB(255, 75, 95)
        or Color3.fromRGB(255, 190, 75)
    frame.BorderSizePixel = 0
    frame.ZIndex = 6
    frame.Parent = radar

    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = frame

    local dotStroke = Instance.new("UIStroke")
    dotStroke.Color = Color3.fromRGB(255, 255, 255)
    dotStroke.Thickness = 1
    dotStroke.Transparency = 0.2
    dotStroke.Parent = frame

    local label = Instance.new("TextLabel")
    label.Name = "TargetName"
    label.AnchorPoint = Vector2.new(0, 0.5)
    label.Position = UDim2.fromOffset(9, 0)
    label.Size = UDim2.fromOffset(78, 14)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.fromRGB(245, 250, 250)
    label.TextStrokeTransparency = 0.35
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 9
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.ZIndex = 7
    label.Parent = frame

    marker = {frame = frame, label = label, position = Vector2.new(RADAR_SIZE / 2, RADAR_SIZE / 2)}
    radarDots[root] = marker
    return marker
end

local function updateRadarDots(radar, targets, origin, camera, deltaTime)
    local center = Vector2.new(110, 110)
    local displayRadius = 96
    local seen = {}

    local look = camera.CFrame.LookVector
    local flatForward = Vector3.new(look.X, 0, look.Z)
    if flatForward.Magnitude < 0.001 then
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        flatForward = root and Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
            or Vector3.new(0, 0, -1)
    end
    flatForward = flatForward.Unit
    local flatRight = flatForward:Cross(Vector3.new(0, 1, 0)).Unit

    for _, target in ipairs(targets) do
        local root = target.root
        if root and root.Parent then
            seen[root] = true
            local marker = getRadarMarker(root, radar, target.name or "CIBLE", target.isPlayer)
            local offset = root.Position - origin
            local forwardDistance = offset:Dot(flatForward)
            local rightDistance = offset:Dot(flatRight)

            -- Devant = haut, derrière = bas. La position tourne avec la caméra.
            local raw = Vector2.new(rightDistance, -forwardDistance) / RADAR_RANGE * displayRadius
            if raw.Magnitude > displayRadius then
                raw = raw.Unit * displayRadius
            end

            local targetPosition = center + raw
            local alpha = 1 - math.exp(-math.max(deltaTime, 0) * 18)
            marker.position = marker.position:Lerp(targetPosition, alpha)
            marker.frame.Position = UDim2.fromOffset(marker.position.X, marker.position.Y)
            marker.label.Text = string.format("%s  %.0f st", target.name or "CIBLE", offset.Magnitude)
            marker.frame.Visible = true
        end
    end

    for root, marker in pairs(radarDots) do
        if not seen[root] then
            if marker.frame then marker.frame:Destroy() end
            radarDots[root] = nil
        end
    end
end

local function startRadar()
    if radarEnabled then return end

    radarEnabled = true
    radarUpdateTimer = 0
    radarBeepTimer = 0
    local npcScanTimer = 0
    local cachedNPCs = {}
    local activeTargets = {}

    local radar, border, sweep, title = createRadar()

    radarSound = Instance.new("Sound")
    radarSound.Name = "RadarBeep"
    radarSound.SoundId = RADAR_SOUND_ID
    radarSound.Volume = 0.2
    radarSound.Parent = game:GetService("SoundService")

    cyberFeedback("radarOn", "RADAR : BALAYAGE ACTIF", Color3.fromRGB(0, 255, 205), 0.18)
    radarConnection = RunService.RenderStepped:Connect(function(deltaTime)
        if not radarEnabled or not radarGui or not radarGui.Parent then return end

        -- L'interface et les positions sont recalculées à chaque frame (jusqu'à 60+ FPS).
        sweep.Rotation = (sweep.Rotation + deltaTime * 90) % 360
        radarUpdateTimer += deltaTime
        radarBeepTimer += deltaTime

        local character = player.Character
        local localRoot = character and character:FindFirstChild("HumanoidRootPart")
        local camera = Workspace.CurrentCamera
        if not localRoot or not camera then return end

        if radarUpdateTimer >= 0.15 then
            radarUpdateTimer = 0
            local targets = {}
            local playerCharacters = {}

            for _, targetPlayer in ipairs(Players:GetPlayers()) do
                if targetPlayer ~= player and targetPlayer.Character then
                    local model = targetPlayer.Character
                    playerCharacters[model] = true
                    local root = model:FindFirstChild("HumanoidRootPart")
                    local humanoid = model:FindFirstChildOfClass("Humanoid")
                    if root and humanoid and humanoid.Health > 0 then
                        local distance = (root.Position - localRoot.Position).Magnitude
                        if distance <= RADAR_RANGE then
                            table.insert(targets, {
                                root = root,
                                distance = distance,
                                name = targetPlayer.DisplayName or targetPlayer.Name,
                                isPlayer = true
                            })
                        end
                    end
                end
            end

            -- Les PNJ sont rescannés moins souvent pour limiter le coût CPU.
            npcScanTimer += 0.15
            if npcScanTimer >= 1 then
                npcScanTimer = 0
                table.clear(cachedNPCs)
                for _, model in ipairs(Workspace:GetDescendants()) do
                    if model:IsA("Model") and model ~= character and not playerCharacters[model] then
                        local humanoid = model:FindFirstChildOfClass("Humanoid")
                        local root = model:FindFirstChild("HumanoidRootPart")
                        if humanoid and root and humanoid.Health > 0 then
                            table.insert(cachedNPCs, {model = model, humanoid = humanoid, root = root})
                        end
                    end
                end
            end

            for _, npc in ipairs(cachedNPCs) do
                if npc.model.Parent and npc.root.Parent and npc.humanoid.Parent
                    and npc.humanoid.Health > 0 and not playerCharacters[npc.model] then
                    local distance = (npc.root.Position - localRoot.Position).Magnitude
                    if distance <= RADAR_RANGE then
                        table.insert(targets, {
                            root = npc.root,
                            distance = distance,
                            name = npc.model.Name,
                            isPlayer = false
                        })
                    end
                end
            end

            table.sort(targets, function(a, b) return a.distance < b.distance end)
            while #targets > RADAR_MAX_TARGETS do table.remove(targets) end
            activeTargets = targets

            local hasTargets = #activeTargets > 0
            if hasTargets then
                border.Color = Color3.fromRGB(255, 75, 95)
                title.TextColor3 = Color3.fromRGB(255, 105, 120)
                title.Text = string.format("RADAR  •  %d CIBLE(S)", #activeTargets)
                sweep.BackgroundColor3 = Color3.fromRGB(255, 90, 105)
            else
                border.Color = Color3.fromRGB(40, 220, 180)
                title.TextColor3 = Color3.fromRGB(70, 235, 190)
                title.Text = "RADAR  •  SCAN"
                sweep.BackgroundColor3 = Color3.fromRGB(0, 255, 210)
            end
        end

        -- Les marqueurs sont interpolés à chaque frame pour un mouvement fluide.
        updateRadarDots(radar, activeTargets, localRoot.Position, camera, deltaTime)

        if #activeTargets > 0 then
                local nearestDistance = (activeTargets[1].root.Position - localRoot.Position).Magnitude

                -- Intervalle réduit : le bip accélère davantage à l'approche d'une cible.
                local distanceRatio = math.clamp(nearestDistance / RADAR_RANGE, 0, 1)
                local beepInterval = 0.05 + distanceRatio * 0.35

                if radarBeepTimer >= beepInterval then
                    radarBeepTimer = 0

                    if radarSound.IsPlaying then
                        radarSound:Stop()
                    end

                    radarSound.TimePosition = 0.3
                    radarSound:Play()
                end
            else
                radarBeepTimer = 0
            end
    end)
end

local function stopRadar()
    local wasActive = radarEnabled
    radarEnabled = false
    if wasActive then
        cyberFeedback("radarOff", "RADAR : VEILLE", Color3.fromRGB(0, 255, 205), 0.15)
    end

    if radarConnection then
        radarConnection:Disconnect()
        radarConnection = nil
    end

    -- Le son de charge du CLIC-TP est partagé avec le radar :
    -- on l'arrête si nécessaire, mais on ne détruit pas son instance.
    stopTeleportChargeSound()

    if radarSound then
        radarSound:Stop()
        radarSound:Destroy()
        radarSound = nil
    end

    if radarGui then
        radarGui:Destroy()
        radarGui = nil
    end

    for root, marker in pairs(radarDots) do
        if marker.frame then marker.frame:Destroy() end
        radarDots[root] = nil
    end
    table.clear(radarDots)
end

local function toggleRadar()
    if radarEnabled then
        stopRadar()
    else
        startRadar()
    end

    showRobloxNotification("RADAR", radarEnabled)
end

local function destroyRadar()
    if radarEnabled or radarGui or radarSound then
        stopRadar()
    end
end

-- ============ RACCOURCIS CLAVIER F1 À F8 ============

UserInputService.InputBegan:Connect(function(input, processed)

    -- F7 : active/désactive uniquement l'état visuel du bouton CLIC-TP.
    if input.KeyCode == Enum.KeyCode.F7 then
        setClickTeleportEnabled(not clickTeleportEnabled)
        showRobloxNotification("CLIC-TP", clickTeleportEnabled)
        return
    end

    if not processed then
        keys[input.KeyCode] = true
    else
        return
    end

    -- F1 : ESP
    if input.KeyCode == Enum.KeyCode.F1 then
        if espEnabled then
            stopESP()
        else
            startESP()
        end

        showRobloxNotification("ESP", espEnabled)
        return
    end

    -- F2 : AIMBOT
    if input.KeyCode == Enum.KeyCode.F2 then
        aimbotEnabled = not aimbotEnabled

        aimbotButton.Text = aimbotEnabled
            and "AIMBOT : ON"
            or "AIMBOT : OFF"

        aimbotButton.BackgroundColor3 = aimbotEnabled
            and GREEN
            or RED

        if not aimbotEnabled then
            stopAimTracking()
        end

        cyberFeedback(
            aimbotEnabled and "aimOn" or "aimOff",
            aimbotEnabled and "SYSTÈME DE VISÉE ARMÉ" or "SYSTÈME DE VISÉE ARRÊTÉ",
            Color3.fromRGB(255, 65, 125)
        )
        showRobloxNotification("AIMBOT", aimbotEnabled)
        return
    end

    -- F3 : NOCLIP, bloque également l'action native de Roblox
    ContextActionService:BindActionAtPriority(
        "NoclipHotkey",
        function(actionName, inputState, inputObject)
            if inputState == Enum.UserInputState.Begin then
                if noclip then
                    stopNoclip()
                else
                    startNoclip()
                end

                showRobloxNotification("NOCLIP", noclip)
            end

            return Enum.ContextActionResult.Sink
        end,
        false,
        Enum.ContextActionPriority.High.Value + 1000,
        Enum.KeyCode.F3
    )

    -- F4 : INVISIBILITY
    if input.KeyCode == Enum.KeyCode.F4 then
        toggleInvisibility()

        showRobloxNotification("INVISIBILITY", invisibilityEnabled)
        return
    end

    -- F5 : VOL
    if input.KeyCode == Enum.KeyCode.F5 then
        if flying then
            stopFlight()
        else
            startFlight()
        end

        showRobloxNotification("VOL", flying)
        return
    end

    -- F6 : RADAR
    if input.KeyCode == Enum.KeyCode.F6 then
        toggleRadar()
        return
    end

    -- F8 : OUVRIR / FERMER LE MENU
    if input.KeyCode == Enum.KeyCode.F8 then
        if menuOpen then
            closeMenu()
        else
            openMenu()
        end

        return
    end
end)

-- Gestion des touches relâchées
UserInputService.InputEnded:Connect(function(input)
    keys[input.KeyCode] = false
end)


-- ============================================================================
-- 17 | GESTION DU RESPAWN
-- ============================================================================

player.CharacterAdded:Connect(function(character)
    if flying then
        stopFlight()
    end

    if noclip then
        stopNoclip()
    end

    table.clear(keys)

    local humanoid = character:WaitForChild("Humanoid", 10)
    if humanoid then
        humanoid.WalkSpeed = walkSpeed
    end
end)


-- ============================================================================
-- 18 | INITIALISATION DES VALEURS
-- ============================================================================

task.defer(function()
    local character = player.Character
    if not character then return end

    local humanoid = character:WaitForChild("Humanoid", 10)
    if humanoid then
        humanoid.WalkSpeed = walkSpeed
    end
end)


-- ============================================================================
-- 19 | DÉPLACEMENT DE L’INTERFACE
-- ============================================================================

local function updateMenuPosition(inputPosition)
    local camera = workspace.CurrentCamera
    if not camera or not dragStart or not panelStartPosition then
        return
    end

    local viewport = camera.ViewportSize
    local delta = inputPosition - dragStart

    -- Position initiale convertie en coordonnées absolues
    local startX = panelStartPosition.X.Scale * viewport.X
        + panelStartPosition.X.Offset

    local startY = panelStartPosition.Y.Scale * viewport.Y
        + panelStartPosition.Y.Offset

    local x = math.clamp(
        startX + delta.X,
        PANEL_WIDTH / 2,
        viewport.X - PANEL_WIDTH / 2
    )

    local y = math.clamp(
        startY + delta.Y,
        PANEL_HEIGHT / 2,
        viewport.Y - PANEL_HEIGHT / 2
    )

    panel.Position = UDim2.fromOffset(x, y)
end

titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        draggingMenu = true
        playCyberSound("uiFocus", 0.07)
        dragStart = input.Position
        panelStartPosition = panel.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not draggingMenu then return end

    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

        updateMenuPosition(input.Position)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        draggingMenu = false
        dragStart = nil
        panelStartPosition = nil
    end
end)


-- ============================================================================
-- 20 | MODULE SPÉCIFIQUE MM2
-- ============================================================================


local function isMM2()
    local placeId = game.PlaceId
    local name = tostring(game.Name):lower()

    local knownPlaces = {
        [142823291] = true,
        [207419735] = true,
        [251656849] = true,
        [255821052] = true,
    }

    if knownPlaces[placeId] then
        return true
    end

    if name:find("murder mystery", 1, true)
        or name:find("murder mystery 2", 1, true) then
        return true
    end

    if workspace:FindFirstChild("GunDrop")
        or workspace:FindFirstChild("MM2") then
        return true
    end

    return false
end

onMM2 = isMM2()

-- INTERFACE MM2
-- AFFICHAGE DES RÔLES
local mm2Bottom = Instance.new("Frame")
mm2Bottom.Name = "MM2BottomRoles"
mm2Bottom.AnchorPoint = Vector2.new(0.5, 1)
mm2Bottom.Position = UDim2.new(0.5, 0, 1, -885)
mm2Bottom.Size = UDim2.fromOffset(460, 46)
mm2Bottom.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
mm2Bottom.BackgroundTransparency = 0.5
mm2Bottom.Visible = false
mm2Bottom.ZIndex = 10000
mm2Bottom.Parent = gui

local bottomCorner = Instance.new("UICorner")
bottomCorner.CornerRadius = UDim.new(0, 10)
bottomCorner.Parent = mm2Bottom

-- COLONNE MURDER
local murderCol = Instance.new("Frame")
murderCol.AnchorPoint = Vector2.new(0, 0.5)
murderCol.Position = UDim2.new(0, 10, 0.5, 0)
murderCol.Size = UDim2.fromOffset(215, 38)
murderCol.BackgroundTransparency = 1
murderCol.Parent = mm2Bottom

local murderTag = Instance.new("TextLabel")
murderTag.Size = UDim2.new(1, 0, 0, 14)
murderTag.Position = UDim2.new(0, 0, 0, 0)
murderTag.BackgroundTransparency = 1
murderTag.Text = "MURDER"
murderTag.TextColor3 = Color3.fromRGB(255, 90, 90)
murderTag.Font = Enum.Font.GothamBold
murderTag.TextSize = 11
murderTag.TextXAlignment = Enum.TextXAlignment.Center
murderTag.Parent = murderCol

local murderName = Instance.new("TextLabel")
murderName.Size = UDim2.new(1, 0, 0, 22)
murderName.Position = UDim2.new(0, 0, 0, 15)
murderName.BackgroundTransparency = 1
murderName.Text = "?"
murderName.TextColor3 = WHITE
murderName.Font = Enum.Font.GothamBold
murderName.TextScaled = true
murderName.TextWrapped = true
murderName.TextTruncate = Enum.TextTruncate.AtEnd
murderName.TextXAlignment = Enum.TextXAlignment.Center
murderName.Parent = murderCol

-- SÉPARATEUR CENTRAL
local divider = Instance.new("Frame")
divider.AnchorPoint = Vector2.new(0.5, 0.5)
divider.Position = UDim2.new(0.5, 0, 0.5, 0)
divider.Size = UDim2.fromOffset(1, 34)
divider.BackgroundColor3 = Color3.fromRGB(70, 80, 90)
divider.BorderSizePixel = 0
divider.Parent = mm2Bottom

-- COLONNE SHERIFF
local sheriffCol = Instance.new("Frame")
sheriffCol.AnchorPoint = Vector2.new(1, 0.5)
sheriffCol.Position = UDim2.new(1, -10, 0.5, 0)
sheriffCol.Size = UDim2.fromOffset(215, 38)
sheriffCol.BackgroundTransparency = 1
sheriffCol.Parent = mm2Bottom

local sheriffTag = Instance.new("TextLabel")
sheriffTag.Size = UDim2.new(1, 0, 0, 14)
sheriffTag.Position = UDim2.new(0, 0, 0, 0)
sheriffTag.BackgroundTransparency = 1
sheriffTag.Text = "SHERIFF"
sheriffTag.TextColor3 = Color3.fromRGB(100, 170, 255)
sheriffTag.Font = Enum.Font.GothamBold
sheriffTag.TextSize = 11
sheriffTag.TextXAlignment = Enum.TextXAlignment.Center
sheriffTag.Parent = sheriffCol

local sheriffName = Instance.new("TextLabel")
sheriffName.Size = UDim2.new(1, 0, 0, 22)
sheriffName.Position = UDim2.new(0, 0, 0, 15)
sheriffName.BackgroundTransparency = 1
sheriffName.Text = "?"
sheriffName.TextColor3 = WHITE
sheriffName.Font = Enum.Font.GothamBold
sheriffName.TextScaled = true
sheriffName.TextWrapped = true
sheriffName.TextTruncate = Enum.TextTruncate.AtEnd
sheriffName.TextXAlignment = Enum.TextXAlignment.Center
sheriffName.Parent = sheriffCol

-- DÉTECTION DES RÔLES
local SHERIFF_TOOLS = {"Gun", "Revolver", "SheriffGun", "Pistol"}
local MURDER_TOOLS = {"Knife", "MurdererKnife", "KnifeTool"}

local function hasTool(p, toolNames)
    local chr = p.Character
    if not chr then return false end

    local humanoid = chr:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return false
    end

    local bp = p:FindFirstChild("Backpack")
    if bp then
        for _, name in ipairs(toolNames) do
            if bp:FindFirstChild(name) then
                return true
            end
        end
    end

    for _, desc in ipairs(chr:GetDescendants()) do
        if desc:IsA("Tool") then
            for _, name in ipairs(toolNames) do
                if desc.Name == name then
                    return true
                end
            end
        end
    end

    return false
end

local function findSheriff()
    for _, p in ipairs(Players:GetPlayers()) do
        if hasTool(p, SHERIFF_TOOLS) then
            return p
        end
    end

    return nil
end

local function findMurderer()
    for _, p in ipairs(Players:GetPlayers()) do
        if hasTool(p, MURDER_TOOLS) then
            return p
        end
    end

    return nil
end

local previousRoundState = false

local function scanRoles()
    if not onMM2 then return end

    local murder = findMurderer()
    local sheriff = findSheriff()

    inRound = (murder ~= nil) or (sheriff ~= nil)
    if inRound ~= previousRoundState then
        previousRoundState = inRound
        cyberFeedback(
            "mm2Alert",
            inRound and "MANCHE DÉTECTÉE" or "MANCHE TERMINÉE",
            Color3.fromRGB(255, 100, 115),
            0.18
        )
    end

    -- Afficher l'overlay uniquement pendant une partie
    mm2Bottom.Visible = inRound

    -- Actualiser les noms des rôles
    murderName.Text = murder and murder.Name or "?"
    sheriffName.Text = sheriff and sheriff.Name or "?"
end

if onMM2 then
    scanRoles()

    task.spawn(function()
        while gui.Parent do
            task.wait(0.5)
            scanRoles()
        end
    end)
end

-- RÉCUPÉRATION DE L'ARME DU SHERIFF
if onMM2 then
    workspace.ChildAdded:Connect(function(child)
        if child.Name == "GunDrop" then
            local cb = Instance.new("BindableFunction")

            cb.OnInvoke = function(arg)
                if arg == "Get gun!" then
                    local chr = player.Character
                    local head = chr and chr:FindFirstChild("Head")

                    if head and child.Parent then
                        if child:IsA("BasePart") then
                            child.CFrame = CFrame.new(head.Position)
                        elseif child:IsA("Model") then
                            child:PivotTo(CFrame.new(head.Position))
                        end
                    end
                end
            end

            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "Le sheriff est mort !",
                Text = "Prendre son arme ?",
                Duration = 5,
                Button1 = "Ignorer",
                Button2 = "Get gun!",
                Callback = cb
            })
        end
    end)
end


-- ============================================================================
-- 21 | NETTOYAGE FINAL ET DÉCONNEXION
-- ============================================================================

if script then
    script.Destroying:Connect(function()
        stopFling()
        stopSpy()
        stopFlight()
        stopNoclip()
        stopESP()
        stopGunESP()
        stopStalk()
        stopInvisibility()
        RunService:UnbindFromRenderStep("PlayerControlPersistentFOV")
        stopFollow()
        stopAimTracking()
        aimbotLockedTarget = nil
        clearStalkPath()
        destroyRadar()
        clickTeleportEnabled = false
        clickTeleportToken += 1
        cancelClickTeleportHold()
        if walkSpeedConnection then walkSpeedConnection:Disconnect(); walkSpeedConnection = nil end
        if invisibilityHeartbeat then invisibilityHeartbeat:Disconnect(); invisibilityHeartbeat = nil end
        if invisibilityKeyConnection then invisibilityKeyConnection:Disconnect(); invisibilityKeyConnection = nil end
        ContextActionService:UnbindAction("NoclipHotkey")
        ContextActionService:UnbindAction("InvisibilityHotkey")

        for _, toast in ipairs(cyberFeedbackObjects) do
            if toast and toast.Parent then toast:Destroy() end
        end
        table.clear(cyberFeedbackObjects)
    end)
end

game:GetService("StarterGui"):SetCore("SendNotification",{
	Title = "Masterclass.lua", -- Requis
	Text = "Script chargé !", -- Requis
})
-- Aucun son ni toast de démarrage.
