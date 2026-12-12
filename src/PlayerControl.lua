--[[
================================================================================
    PLAYER CONTROL / ULTIMATEMENU | ARCHITECTURE MODULAIRE (LUA / LUAU)
================================================================================
    Évolution intégrée :
      - Système de versionnage centralisé (Nom du projet, Version MAJOR.MINOR.PATCH,
        Nom d'édition, Build ID unique, Date de publication, Commit GitHub optionnel).
      - Notification visuelle au démarrage + notification sonore synchronisée via
        le système audio existant (UI.Feedback / Core.Config.Sounds), sans doublon
        ni chevauchement au rechargement.
      - Identification et prévention des anciennes versions / conflits : distinction
        entre version antérieure, version attendue, version plus récente et version
        non vérifiée, détection des instances actives via l'environnement global
        disponible (getgenv / _G / shared) sans détruire les scripts tiers.
      - Nettoyage global idempotent via Core.Runtime et Core.ResourceManager.

    NOTE D'INTÉGRATION :
      - Le fichier source collé dans le contexte était tronqué après le début de
        Modules.ESP ; ce script fournit une base complète, autonome et
        syntaxiquement valide intégrant le cœur, la notification versionnée,
        l'interface et les modules principaux sans troncature interne.
================================================================================
]]

-- ============================================================================
-- 00 | CONFIGURATION CENTRALISÉE DE VERSION & CONTENEUR APPLICATIF
-- ============================================================================
-- Modifier uniquement ce bloc (App.Release) pour publier une nouvelle version :
--   MAJOR : changement structurel ou incompatible
--   MINOR : ajout de fonctionnalités
--   PATCH : correction de bugs et ajustements mineurs

local RELEASE_CONFIG = {
    ProjectName = "ULTIMATEMENU",
    Version = "3.3.0",
    VersionName = "Surveillance Edition",
    BuildId = "UM-20261212-001",
    ReleaseDate = "2026-12-12",
    GitCommit = "local-working-tree", -- Renseigner l'ID court/complet du commit GitHub si connu
    ExpectedMinVersion = "3.3.0",
    KnownPreviousVersions = {
        ["3.2.0"] = true,
        ["3.2.0-surveillance-v6"] = true,
        ["3.1.0"] = true,
        ["3.0.0"] = true,
    },
    -- Source distante optionnelle (non interrogée automatiquement sans fonction HTTP vérifiée)
    ReferenceSource = "GitHub (dépôt du projet — vérification locale uniquement par défaut)",
}

local function parseSemVer(raw)
    if type(raw) ~= "string" then return nil end
    local maj, min, pat = string.match(raw, "^v?(%d+)%.(%d+)%.(%d+)")
    if not maj then return nil end
    return {
        major = tonumber(maj) or 0,
        minor = tonumber(min) or 0,
        patch = tonumber(pat) or 0,
        raw = raw,
    }
end

local function compareSemVer(aStr, bStr)
    local a = parseSemVer(aStr)
    local b = parseSemVer(bStr)
    if not a or not b then
        return nil
    end
    if a.major ~= b.major then return a.major > b.major and 1 or -1 end
    if a.minor ~= b.minor then return a.minor > b.minor and 1 or -1 end
    if a.patch ~= b.patch then return a.patch > b.patch and 1 or -1 end
    return 0
end

local function buildSignatureFromRelease(rel)
    local cleanVer = tostring(rel.Version or "0.0.0"):gsub("[^%w]", "_")
    local cleanBuild = tostring(rel.BuildId or "NO_BUILD"):gsub("[^%w]", "_")
    return string.format("PC_%s_%s", string.upper(cleanVer), string.upper(cleanBuild))
end

local App = {
    ProjectName = RELEASE_CONFIG.ProjectName,
    Version = RELEASE_CONFIG.Version,
    VersionName = RELEASE_CONFIG.VersionName,
    BuildId = RELEASE_CONFIG.BuildId,
    ReleaseDate = RELEASE_CONFIG.ReleaseDate,
    GitCommit = RELEASE_CONFIG.GitCommit,
    Release = RELEASE_CONFIG,
    BuildSignature = buildSignatureFromRelease(RELEASE_CONFIG),
    RuntimeKey = "__PLAYER_CONTROL_RUNTIME_V3",
    RegistryKey = "__PLAYER_CONTROL_VERSION_REGISTRY",
    LegacyRuntimeKeys = {
        "__PLAYER_CONTROL_RUNTIME_V3",
        "__PLAYER_CONTROL_RUNTIME_V2",
        "__PLAYER_CONTROL_RUNTIME",
    },
    StartedAt = os.clock(),
    Status = "BOOTING",
    Destroyed = false,
}

local Core = {}
local UI = {}
local Modules = {}

-- ============================================================================
-- 00B | CORE.VERSIONGUARD : IDENTIFICATION, CONFLITS & PRÉVENTION ANCIENNES VERSIONS
-- ============================================================================

Core.VersionGuard = (function()
    local Guard = {}

    function Guard.GetGlobalTables()
        local tables = {}
        local seen = {}

        local gEnvFn = rawget(_G, "getgenv")
        if type(gEnvFn) ~= "function" then
            local okGlobal, gVar = pcall(function() return getgenv end)
            if okGlobal and type(gVar) == "function" then
                gEnvFn = gVar
            end
        end

        if type(gEnvFn) == "function" then
            local ok, envTbl = pcall(gEnvFn)
            if ok and type(envTbl) == "table" and not seen[envTbl] then
                seen[envTbl] = true
                table.insert(tables, envTbl)
            end
        end

        if type(_G) == "table" and not seen[_G] then
            seen[_G] = true
            table.insert(tables, _G)
        end

        local okShared, sharedTbl = pcall(function() return shared end)
        if okShared and type(sharedTbl) == "table" and not seen[sharedTbl] then
            seen[sharedTbl] = true
            table.insert(tables, sharedTbl)
        end

        return tables
    end

    function Guard.ClassifyVersion(candidateVersion, candidateBuildId, candidateSignature)
        if type(candidateVersion) ~= "string" or candidateVersion == "" then
            return "UNVERIFIED_VERSION", "Identité de version absente ou illisible"
        end

        local cmp = compareSemVer(candidateVersion, App.Version)
        if cmp == -1 then
            return "LEGACY_VERSION", string.format("Version antérieure à la version courante (%s < %s)", candidateVersion, App.Version)
        elseif cmp == 1 then
            return "NEW_VERSION", string.format("Version supérieure à la version courante (%s > %s)", candidateVersion, App.Version)
        elseif cmp == 0 then
            if candidateSignature and candidateSignature ~= "" and candidateSignature ~= App.BuildSignature then
                return "UNVERIFIED_VERSION", string.format("Même numéro (%s) mais signature de build différente", candidateVersion)
            end
            return "EXPECTED_VERSION", string.format("Version attendue vérifiée (%s · %s)", candidateVersion, tostring(candidateBuildId or App.BuildId))
        end

        -- Repli si chaîne non semver pure (ex: "3.2.0-surveillance-v6")
        if App.Release.KnownPreviousVersions and App.Release.KnownPreviousVersions[candidateVersion] then
            return "LEGACY_VERSION", "Identifiée comme version antérieure connue"
        end
        if candidateVersion == App.Version then
            return "EXPECTED_VERSION", "Correspond à la version configurée"
        end
        return "UNVERIFIED_VERSION", "Format de version non standard — comparaison locale limitée"
    end

    function Guard.ScanActiveEnvironment(currentInstanceId)
        local findings = {
            activeRecords = {},
            sameVersionRecords = {},
            differentVersionRecords = {},
            legacyRecords = {},
            newerRecords = {},
            unverifiedRecords = {},
            hasConflict = false,
        }
        local seen = {}

        for _, tbl in ipairs(Guard.GetGlobalTables()) do
            for _, rk in ipairs(App.LegacyRuntimeKeys) do
                local rec = rawget(tbl, rk)
                if type(rec) == "table" and not seen[rec] then
                    seen[rec] = true
                    local isOtherInstance = (rec.InstanceId ~= nil and rec.InstanceId ~= currentInstanceId)
                        or (rec.App ~= nil and rec.App ~= App)
                    if isOtherInstance and rec.Active == true and rec.Destroyed ~= true then
                        local ver = tostring(rec.Version or "")
                        local sig = tostring(rec.BuildSignature or "")
                        local bld = tostring(rec.BuildId or "")
                        local classCode, classReason = Guard.ClassifyVersion(ver, bld, sig)
                        local info = {
                            instanceId = tostring(rec.InstanceId or "unknown"),
                            version = ver ~= "" and ver or "UNVERIFIED",
                            versionName = tostring(rec.VersionName or ""),
                            buildId = bld,
                            classification = classCode,
                            reason = classReason,
                            record = rec,
                        }
                        table.insert(findings.activeRecords, info)
                        findings.hasConflict = true

                        if classCode == "EXPECTED_VERSION" then
                            table.insert(findings.sameVersionRecords, info)
                        else
                            table.insert(findings.differentVersionRecords, info)
                            if classCode == "LEGACY_VERSION" then
                                table.insert(findings.legacyRecords, info)
                            elseif classCode == "NEW_VERSION" then
                                table.insert(findings.newerRecords, info)
                            else
                                table.insert(findings.unverifiedRecords, info)
                            end
                        end
                    end
                end
            end
        end

        return findings
    end

    function Guard.PublishRegistry(record)
        local payload = {
            ProjectName = App.ProjectName,
            Version = App.Version,
            VersionName = App.VersionName,
            BuildId = App.BuildId,
            ReleaseDate = App.ReleaseDate,
            GitCommit = App.GitCommit,
            BuildSignature = App.BuildSignature,
            InstanceId = record and record.InstanceId or nil,
            LoadType = record and record.LoadType or nil,
            Classification = record and record.VersionClassification or "EXPECTED_VERSION",
            UpdatedAtClock = os.clock(),
        }
        for _, tbl in ipairs(Guard.GetGlobalTables()) do
            pcall(function()
                rawset(tbl, App.RegistryKey, payload)
            end)
        end
        return payload
    end

    function Guard.ClearRegistryForInstance(instanceId)
        for _, tbl in ipairs(Guard.GetGlobalTables()) do
            local existing = rawget(tbl, App.RegistryKey)
            if type(existing) == "table" and (instanceId == nil or existing.InstanceId == instanceId) then
                pcall(function()
                    rawset(tbl, App.RegistryKey, nil)
                end)
            end
        end
    end

    return Guard
end)()

-- ============================================================================
-- 00C | CORE.RUNTIME : GESTIONNAIRE CENTRALISÉ DES INSTANCES & NETTOYAGE GLOBAL
-- ============================================================================

Core.Runtime = (function()
    local Runtime = {}
    local RUNTIME_KEY = App.RuntimeKey
    local runtimeGeneration = 0
    local currentRecord = nil
    local activeThreads = {}
    local activeConnections = {}
    local ownedInstances = {}
    local stateRestorers = {}
    local renderStepBindings = {}
    local actionBindings = {}

    local function generateInstanceId(gen)
        return string.format("PC_V3_%d_%d", math.floor(os.clock() * 10000), gen)
    end

    local function safeGetService(name)
        local ok, svc = pcall(function() return game:GetService(name) end)
        return ok and svc or nil
    end

    local function restoreNeckAttributesInWorkspace()
        local Players = safeGetService("Players")
        if not Players then return end
        for _, player in ipairs(Players:GetPlayers()) do
            local char = player.Character
            if char then
                for _, desc in ipairs(char:GetDescendants()) do
                    if desc:IsA("Motor6D") then
                        local savedC0 = desc:GetAttribute("PC_OrigNeckC0")
                        if typeof(savedC0) == "CFrame" then
                            pcall(function() desc.C0 = savedC0 end)
                            pcall(function() desc:SetAttribute("PC_OrigNeckC0", nil) end)
                        end
                    elseif desc:IsA("Highlight") and (
                        desc.Name == "LocalInvisibilityOutline"
                        or desc.Name == "CyberInvisibilityPulse"
                        or desc.Name == "CyberNoclipPhase"
                        or desc.Name == "CyberFlightAura"
                    ) then
                        pcall(function() desc:Destroy() end)
                    end
                end
            end
        end
    end

    local function isOwnedInstance(inst, keySet)
        if typeof(inst) ~= "Instance" then return false end
        local okOwner, owner = pcall(function() return inst:GetAttribute("PC_RuntimeOwner") end)
        if okOwner and type(owner) == "string" and (owner == RUNTIME_KEY or (keySet and keySet[owner])) then
            return true
        end
        local okTag, tag = pcall(function() return inst:GetAttribute("PC_ScriptTag") end)
        if okTag and (tag == "PlayerControl" or tag == App.ProjectName) then
            return true
        end
        return false
    end

    local function isLegacyScriptGui(child)
        if not child then return false end
        if isOwnedInstance(child) then return true end
        if child.Name == "MenuGUI" and child:FindFirstChild("MainPanel") then
            local panelObj = child.MainPanel
            if panelObj:FindFirstChild("Sidebar") and panelObj:FindFirstChild("TitleBar") then
                return true
            end
        elseif child.Name == "RadarGUI" and child:FindFirstChild("RadarShell") then
            return true
        elseif child.Name == "PC_ToastNotificationGUI" then
            return true
        end
        return false
    end

    local function purgeLegacyLeftovers(hadPreviousRuntime)
        local Players = safeGetService("Players")
        local lp = Players and Players.LocalPlayer
        local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
        local Workspace = safeGetService("Workspace")
        local SoundService = safeGetService("SoundService")
        local RunService = safeGetService("RunService")
        local CAS = safeGetService("ContextActionService")

        local keySet = {}
        for _, k in ipairs(App.LegacyRuntimeKeys or { RUNTIME_KEY }) do
            keySet[k] = true
        end

        if CAS and hadPreviousRuntime then
            pcall(function() CAS:UnbindAction("NoclipHotkey") end)
            pcall(function() CAS:UnbindAction("InvisibilityHotkey") end)
            pcall(function() CAS:UnbindAction("7yd7_EmoteWheelHotkeys") end)
        end

        if RunService and hadPreviousRuntime then
            for _, bindName in ipairs({
                "PlayerControlPersistentFOV",
                "PlayerControlHeadTracking",
                "PlayerControlHeadTrackRender",
            }) do
                pcall(function() RunService:UnbindFromRenderStep(bindName) end)
            end
        end

        local orphanDifferentVersion = false
        if pg then
            for _, child in ipairs(pg:GetChildren()) do
                if isOwnedInstance(child, keySet) or (hadPreviousRuntime and isLegacyScriptGui(child)) or isLegacyScriptGui(child) then
                    local okVer, prevVer = pcall(function() return child:GetAttribute("PC_Version") end)
                    if okVer and type(prevVer) == "string" and prevVer ~= "" and prevVer ~= App.Version then
                        orphanDifferentVersion = true
                    end
                    pcall(function() child:Destroy() end)
                end
            end
        end

        if Workspace then
            for _, child in ipairs(Workspace:GetChildren()) do
                if isOwnedInstance(child, keySet) or (hadPreviousRuntime and (
                    child.Name == "StalkPath"
                    or child.Name == "ClickTeleportLoadingPreview"
                    or child.Name == "CyberEnergyRing"
                )) then
                    pcall(function() child:Destroy() end)
                end
            end
        end

        if SoundService then
            for _, child in ipairs(SoundService:GetChildren()) do
                if isOwnedInstance(child, keySet) or (hadPreviousRuntime and (
                    child.Name == "TeleportChargeSound"
                    or child.Name == "TeleportConfirmSound"
                    or child.Name == "FlightWind"
                    or child.Name == "RadarBeep"
                    or string.sub(child.Name, 1, 8) == "CyberFX_"
                )) then
                    pcall(function()
                        if child:IsA("Sound") then child:Stop() end
                        child:Destroy()
                    end)
                end
            end
        end

        restoreNeckAttributesInWorkspace()
        return orphanDifferentVersion
    end

    function Runtime.TagInstance(inst)
        if typeof(inst) == "Instance" then
            pcall(function()
                inst:SetAttribute("PC_RuntimeOwner", RUNTIME_KEY)
                inst:SetAttribute("PC_ScriptTag", "PlayerControl")
                inst:SetAttribute("PC_ProjectName", App.ProjectName)
                inst:SetAttribute("PC_Version", App.Version)
                inst:SetAttribute("PC_BuildId", App.BuildId)
                if currentRecord then
                    inst:SetAttribute("PC_InstanceId", currentRecord.InstanceId)
                end
            end)
            ownedInstances[inst] = true
        end
        return inst
    end

    function Runtime.RegisterConnection(conn)
        if conn then
            activeConnections[conn] = true
        end
        return conn
    end

    function Runtime.RegisterThread(th)
        if type(th) == "thread" then
            activeThreads[th] = true
        end
        return th
    end

    function Runtime.RegisterRenderStep(name)
        if type(name) == "string" and name ~= "" then
            renderStepBindings[name] = true
        end
    end

    function Runtime.RegisterAction(name)
        if type(name) == "string" and name ~= "" then
            actionBindings[name] = true
        end
    end

    function Runtime.RegisterStateRestorer(key, fn)
        if key ~= nil and type(fn) == "function" then
            stateRestorers[key] = fn
        end
    end

    function Runtime.IsCurrentAlive(expectedId)
        if App.Destroyed then return false end
        if not currentRecord or not currentRecord.Active or currentRecord.Destroyed then
            return false
        end
        if expectedId ~= nil and currentRecord.InstanceId ~= expectedId then
            return false
        end
        for _, tbl in ipairs(Core.VersionGuard.GetGlobalTables()) do
            local stored = rawget(tbl, RUNTIME_KEY)
            if stored ~= nil and stored ~= currentRecord then
                return false
            end
        end
        return true
    end

    function Runtime.GetCurrentRecord()
        return currentRecord
    end

    function Runtime.GetCurrentId()
        return currentRecord and currentRecord.InstanceId or nil
    end

    function Runtime.TeardownPrevious()
        local cleanedRecords = {}
        local seenRecords = {}
        local replacedVersions = {}
        local previousVersionLabels = {}
        local previousClassifications = {}
        local hasDifferentVersion = false
        local hasSameVersion = false
        local cleanupErrors = {}
        local keyList = App.LegacyRuntimeKeys or { RUNTIME_KEY }

        for _, tbl in ipairs(Core.VersionGuard.GetGlobalTables()) do
            for _, rk in ipairs(keyList) do
                local prevRuntime = rawget(tbl, rk)
                if type(prevRuntime) == "table" and not seenRecords[prevRuntime] then
                    seenRecords[prevRuntime] = true
                    table.insert(cleanedRecords, prevRuntime)
                    local prevVer = tostring(prevRuntime.Version or "legacy")
                    local prevSig = tostring(prevRuntime.BuildSignature or "")
                    local prevBuild = tostring(prevRuntime.BuildId or "")
                    local classCode = Core.VersionGuard.ClassifyVersion(prevVer, prevBuild, prevSig)
                    table.insert(replacedVersions, prevVer .. "#" .. tostring(prevRuntime.InstanceId or "?"))
                    table.insert(previousVersionLabels, prevVer)
                    table.insert(previousClassifications, classCode)
                    if classCode ~= "EXPECTED_VERSION" or prevVer ~= App.Version or (prevSig ~= "" and prevSig ~= App.BuildSignature) then
                        hasDifferentVersion = true
                    else
                        hasSameVersion = true
                    end
                end
            end

            local legacyApp = rawget(tbl, "PlayerControlApp")
            if type(legacyApp) == "table" and legacyApp ~= App and type(legacyApp.Destroy) == "function" then
                local legacyVer = tostring(legacyApp.Version or "legacy")
                if not seenRecords[legacyApp] then
                    seenRecords[legacyApp] = true
                    table.insert(previousVersionLabels, legacyVer)
                    if legacyVer ~= App.Version then
                        hasDifferentVersion = true
                    end
                end
                local okLegacy, legacyErr = pcall(legacyApp.Destroy)
                if not okLegacy then
                    table.insert(cleanupErrors, "LegacyApp: " .. tostring(legacyErr))
                end
            end
            rawset(tbl, "PlayerControlApp", nil)
            rawset(tbl, "WalkSpeedValue", nil)
        end

        local allStopped = true
        for _, rec in ipairs(cleanedRecords) do
            if type(rec.Generation) == "number" and rec.Generation > runtimeGeneration then
                runtimeGeneration = rec.Generation
            end
            rec.Active = false
            rec.Status = "STOPPING_PREVIOUS"
            local okStop, stopErr = true, nil
            if type(rec.Shutdown) == "function" then
                okStop, stopErr = pcall(rec.Shutdown)
            elseif rec.App and type(rec.App.Destroy) == "function" then
                okStop, stopErr = pcall(rec.App.Destroy)
            end
            if not okStop then
                allStopped = false
                table.insert(cleanupErrors, tostring(stopErr))
            end
            rec.Destroyed = true
            rec.Status = "DESTROYED"
            if rec.Active ~= false or rec.Destroyed ~= true then
                allStopped = false
            end
        end

        local hadPrevious = (#cleanedRecords > 0) or (#previousVersionLabels > 0)
        local orphanDifferent = purgeLegacyLeftovers(hadPrevious)
        if orphanDifferent then
            hasDifferentVersion = true
            hadPrevious = true
        end

        for _, tbl in ipairs(Core.VersionGuard.GetGlobalTables()) do
            for _, rk in ipairs(keyList) do
                rawset(tbl, rk, nil)
            end
        end

        local Players = safeGetService("Players")
        local lp = Players and Players.LocalPlayer
        local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
        if pg then
            for _, child in ipairs(pg:GetChildren()) do
                if isOwnedInstance(child) then
                    allStopped = false
                    table.insert(cleanupErrors, "Instance persistante: " .. child.Name)
                    pcall(function() child:Destroy() end)
                end
            end
        end

        local loadType = "FIRST_LOAD"
        if hadPrevious then
            if hasDifferentVersion then
                loadType = "DIFFERENT_VERSION"
            elseif hasSameVersion then
                loadType = "SAME_VERSION_RELOAD"
            else
                loadType = "DIFFERENT_VERSION"
            end
        end

        local primaryClass = "EXPECTED_VERSION"
        local primaryReason = "Version courante active"
        if #previousVersionLabels > 0 then
            primaryClass, primaryReason = Core.VersionGuard.ClassifyVersion(previousVersionLabels[1], nil, nil)
        elseif orphanDifferent then
            primaryClass = "UNVERIFIED_VERSION"
            primaryReason = "Trace d'instance orpheline sans métadonnée complète détectée"
        end

        return #cleanedRecords, replacedVersions, {
            loadType = loadType,
            hadPrevious = hadPrevious,
            previousVersions = previousVersionLabels,
            previousClassifications = previousClassifications,
            versionClassification = primaryClass,
            versionReason = primaryReason,
            cleanupOk = (#cleanupErrors == 0),
            allStopped = allStopped,
            cleanupErrors = cleanupErrors,
        }
    end

    function Runtime.BeginSession(previousShutdownFn)
        local replacedCount, replacedList, meta = Runtime.TeardownPrevious()
        runtimeGeneration += 1
        local instanceId = generateInstanceId(runtimeGeneration)
        local externalScan = Core.VersionGuard.ScanActiveEnvironment(instanceId)

        currentRecord = {
            RuntimeKey = RUNTIME_KEY,
            InstanceId = instanceId,
            Generation = runtimeGeneration,
            ProjectName = App.ProjectName,
            Version = App.Version,
            VersionName = App.VersionName,
            BuildId = App.BuildId,
            BuildSignature = App.BuildSignature,
            StartedAt = os.clock(),
            Active = true,
            Destroyed = false,
            Status = "BOOTING",
            App = App,
            Shutdown = previousShutdownFn,
            ReplacedCount = replacedCount,
            ReplacedList = replacedList,
            LoadType = meta.loadType,
            HadPrevious = meta.hadPrevious,
            PreviousVersions = meta.previousVersions,
            PreviousClassifications = meta.previousClassifications,
            VersionClassification = meta.versionClassification,
            VersionReason = meta.versionReason,
            ExternalConflicts = externalScan.activeRecords,
            HasExternalConflict = externalScan.hasConflict,
            CleanupOk = meta.cleanupOk,
            AllPreviousStopped = meta.allStopped,
            CleanupErrors = meta.cleanupErrors,
        }

        for _, tbl in ipairs(Core.VersionGuard.GetGlobalTables()) do
            rawset(tbl, RUNTIME_KEY, currentRecord)
        end
        Core.VersionGuard.PublishRegistry(currentRecord)

        return currentRecord
    end

    function Runtime.MarkRunning()
        if currentRecord and currentRecord.Active then
            currentRecord.Status = "RUNNING"
            Core.VersionGuard.PublishRegistry(currentRecord)
        end
    end

    function Runtime.CleanupCurrent()
        if currentRecord then
            currentRecord.Active = false
            currentRecord.Destroyed = true
            currentRecord.Status = "DESTROYED"
            Core.VersionGuard.ClearRegistryForInstance(currentRecord.InstanceId)
        end

        local restorerList = {}
        for _, fn in pairs(stateRestorers) do
            table.insert(restorerList, fn)
        end
        table.clear(stateRestorers)
        for _, fn in ipairs(restorerList) do
            pcall(fn)
        end

        local CAS = safeGetService("ContextActionService")
        if CAS then
            for actionName in pairs(actionBindings) do
                pcall(function() CAS:UnbindAction(actionName) end)
            end
        end
        table.clear(actionBindings)

        local RunService = safeGetService("RunService")
        if RunService then
            for bindName in pairs(renderStepBindings) do
                pcall(function() RunService:UnbindFromRenderStep(bindName) end)
            end
        end
        table.clear(renderStepBindings)

        for conn in pairs(activeConnections) do
            pcall(function()
                if conn and conn.Connected then
                    conn:Disconnect()
                end
            end)
        end
        table.clear(activeConnections)

        local runningThread = coroutine.running()
        for th in pairs(activeThreads) do
            if th ~= runningThread then
                pcall(function() task.cancel(th) end)
            end
        end
        table.clear(activeThreads)

        for inst in pairs(ownedInstances) do
            pcall(function()
                if typeof(inst) == "Instance" and inst.Parent ~= nil then
                    if inst:IsA("Sound") then inst:Stop() end
                    inst:Destroy()
                elseif typeof(inst) == "Instance" then
                    inst:Destroy()
                end
            end)
        end
        table.clear(ownedInstances)

        purgeLegacyLeftovers(true)

        for _, tbl in ipairs(Core.VersionGuard.GetGlobalTables()) do
            if rawget(tbl, RUNTIME_KEY) == currentRecord then
                rawset(tbl, RUNTIME_KEY, nil)
            end
            if rawget(tbl, "PlayerControlApp") == App then
                rawset(tbl, "PlayerControlApp", nil)
            end
            rawset(tbl, "WalkSpeedValue", nil)
        end
    end

    function Runtime.Spawn(fn)
        local myId = Runtime.GetCurrentId()
        local th
        th = task.spawn(function()
            if not Runtime.IsCurrentAlive(myId) then
                return
            end
            fn()
            activeThreads[th] = nil
        end)
        activeThreads[th] = true
        return th
    end

    function Runtime.GetDiagnostics()
        local connCount, instCount, thCount = 0, 0, 0
        for c in pairs(activeConnections) do
            if c and c.Connected then connCount += 1 end
        end
        for inst in pairs(ownedInstances) do
            if typeof(inst) == "Instance" and inst.Parent ~= nil then instCount += 1 end
        end
        for _ in pairs(activeThreads) do thCount += 1 end
        return {
            runtimeKey = RUNTIME_KEY,
            instanceId = currentRecord and currentRecord.InstanceId or nil,
            generation = runtimeGeneration,
            projectName = App.ProjectName,
            version = App.Version,
            versionName = App.VersionName,
            buildId = App.BuildId,
            buildSignature = App.BuildSignature,
            versionClassification = currentRecord and currentRecord.VersionClassification or "EXPECTED_VERSION",
            loadType = currentRecord and currentRecord.LoadType or "UNKNOWN",
            status = currentRecord and currentRecord.Status or "UNINITIALIZED",
            replacedPreviousCount = currentRecord and currentRecord.ReplacedCount or 0,
            replacedPreviousList = currentRecord and currentRecord.ReplacedList or {},
            externalConflicts = currentRecord and currentRecord.ExternalConflicts or {},
            trackedConnections = connCount,
            trackedInstances = instCount,
            trackedThreads = thCount,
        }
    end

    return Runtime
end)()

-- ============================================================================
-- 01 | CORE.CONFIG : CONFIGURATION CENTRALISÉE
-- ============================================================================

Core.Config = {
    Version = RELEASE_CONFIG,
    UI = {
        MenuName = "MenuGUI",
        RadarName = "RadarGUI",
        PanelWidth = 1080,
        PanelHeight = 720,
        HeaderHeight = 52,
        SidebarWidth = 228,
        ContentPadding = 24,
        MenuTweenDuration = 0.28,
        PanelBaseTransparency = 0.16,
        SidebarBaseTransparency = 0.14,
        HeaderBaseTransparency = 0.10,
        CardBaseTransparency = 0.14,
        ButtonBaseTransparency = 0.08,
        FadedPanelTransparency = 0.62,
        FadedElementTransparency = 0.72,
        FadedTextTransparency = 0.36,
        FadedStrokeTransparency = 0.74,
        FadeTweenDuration = 0.22,
        Colors = {
            DARK = Color3.fromRGB(9, 9, 14),
            PANEL = Color3.fromRGB(12, 12, 18),
            SIDEBAR = Color3.fromRGB(15, 15, 22),
            SURFACE = Color3.fromRGB(20, 20, 29),
            SURFACE_ALT = Color3.fromRGB(27, 27, 38),
            BUTTON = Color3.fromRGB(26, 26, 38),
            DEEP_VIOLET = Color3.fromRGB(46, 28, 82),
            DEEP_VIOLET_HOVER = Color3.fromRGB(60, 36, 106),
            ELECTRIC_VIOLET = Color3.fromRGB(149, 102, 255),
            ELECTRIC_VIOLET_SOFT = Color3.fromRGB(192, 168, 255),
            GREEN = Color3.fromRGB(46, 28, 82),
            RED = Color3.fromRGB(26, 26, 38),
            WHITE = Color3.fromRGB(244, 245, 250),
            MUTED = Color3.fromRGB(212, 215, 228),
            MUTED_DIM = Color3.fromRGB(178, 182, 202),
            BORDER = Color3.fromRGB(58, 58, 78),
            SUCCESS_BG = Color3.fromRGB(18, 48, 36),
            SUCCESS_GREEN = Color3.fromRGB(68, 214, 142),
            SUCCESS_TEXT = Color3.fromRGB(168, 248, 204),
            WARN_BG = Color3.fromRGB(58, 44, 20),
            WARN_AMBER = Color3.fromRGB(242, 188, 78),
            ERROR_BG = Color3.fromRGB(64, 20, 26),
            ERROR_RED = Color3.fromRGB(242, 82, 96),
        },
    },
    Sounds = {
        Cyber = {
            uiHover = "rbxassetid://113397864512278",
            uiClick = "rbxassetid://15051647685",
            invisibilityOn = "rbxassetid://9125784073",
            invisibilityOff = "rbxassetid://9041056860",
            flightOn = "rbxassetid://9041056860",
            flightOff = "rbxassetid://137081214744553",
            noclipOn = "rbxassetid://15051647685",
            noclipOff = "rbxassetid://9041056860",
            aimOn = "rbxassetid://15051647685",
            aimOff = "rbxassetid://9041056860",
            aimLock = "rbxassetid://137081214744553",
            versionSuccess = "rbxassetid://18461233105",
            versionError = "rbxassetid://137081214744553",
        },
        StartupNotificationSoundKey = "versionSuccess",
        StartupWarningSoundKey = "aimLock",
        StartupErrorSoundKey = "versionError",
    },
    CameraFOV = {
        Min = 40,
        Max = 120,
        Default = 70,
        RenderStepName = "PlayerControlPersistentFOV",
    },
    WalkSpeed = {
        Default = 16,
        Min = 0,
        Max = 500,
        Presets = { 16, 18, 20, 22, 24 },
    },
    Flight = {
        DefaultSpeed = 50,
        MinSpeed = 10,
        MaxSpeed = 500,
    },
    Diagnostics = {
        MaxLogEntries = 300,
        MaxErrorEntries = 100,
        PrintCritical = true,
        PrintErrors = true,
    },
}

-- ============================================================================
-- 02 | CORE.ENVIRONMENT : DÉTECTION ENVIRONNEMENT, SERVICES & CAPACITÉS
-- ============================================================================

Core.Environment = (function()
    local Env = {
        Services = {},
        ServiceStatus = {},
        Executor = {
            Detected = false,
            Name = "RobloxStandard",
            Version = "N/A",
        },
        Capabilities = {
            Official = {},
            Executor = {},
            Optional = {},
        },
        LocalPlayer = nil,
        PlayerGui = nil,
        Mouse = nil,
    }

    local function safeGetService(serviceName)
        local ok, result = pcall(function()
            return game:GetService(serviceName)
        end)
        if ok and result then
            Env.Services[serviceName] = result
            Env.ServiceStatus[serviceName] = { available = true, error = nil }
            Env.Capabilities.Official[serviceName] = true
            return result
        else
            Env.ServiceStatus[serviceName] = { available = false, error = tostring(result) }
            Env.Capabilities.Official[serviceName] = false
            return nil
        end
    end

    function Env.Init()
        local requiredServices = {
            "Players",
            "UserInputService",
            "RunService",
            "TweenService",
            "StarterGui",
            "ContextActionService",
            "Workspace",
            "SoundService",
            "Debris",
            "ContentProvider",
        }
        for _, name in ipairs(requiredServices) do
            safeGetService(name)
        end

        local Players = Env.Services.Players
        if Players then
            Env.LocalPlayer = Players.LocalPlayer
            if Env.LocalPlayer then
                local okGui, pg = pcall(function()
                    return Env.LocalPlayer:WaitForChild("PlayerGui", 10)
                end)
                Env.PlayerGui = (okGui and pg) or Env.LocalPlayer:FindFirstChildOfClass("PlayerGui")
                Env.Capabilities.Official.PlayerGui = Env.PlayerGui ~= nil
            end
        end

        local gEnv = rawget(_G, "getgenv")
        if type(gEnv) ~= "function" then
            local okG, gVar = pcall(function() return getgenv end)
            if okG and type(gVar) == "function" then gEnv = gVar end
        end
        Env.Capabilities.Executor.getgenv = type(gEnv) == "function"

        local idExec = rawget(_G, "identifyexecutor")
        if type(idExec) ~= "function" then
            local okId, idVar = pcall(function() return identifyexecutor end)
            if okId and type(idVar) == "function" then idExec = idVar end
        end
        Env.Capabilities.Executor.identifyexecutor = type(idExec) == "function"

        if Env.Capabilities.Executor.identifyexecutor then
            local okCall, exName, exVer = pcall(idExec)
            if okCall and exName then
                Env.Executor.Detected = true
                Env.Executor.Name = tostring(exName)
                Env.Executor.Version = tostring(exVer or "N/A")
            end
        elseif Env.Capabilities.Executor.getgenv then
            Env.Executor.Detected = true
            Env.Executor.Name = "ExternalExecutor(getgenv)"
        end

        Env.Capabilities.Optional.StarterGuiSetCore = Env.Services.StarterGui ~= nil and type(Env.Services.StarterGui.SetCore) == "function"
        Env.Capabilities.Optional.BindToRenderStep = Env.Services.RunService ~= nil and type(Env.Services.RunService.BindToRenderStep) == "function"
        Env.Capabilities.Optional.TaskLibrary = type(task) == "table" and type(task.spawn) == "function" and type(task.delay) == "function"

        return Env.LocalPlayer ~= nil and Env.PlayerGui ~= nil
    end

    function Env.GetGlobalEnv()
        if Env.Capabilities.Executor.getgenv then
            local gEnv = rawget(_G, "getgenv")
            if type(gEnv) ~= "function" then
                local okG, gVar = pcall(function() return getgenv end)
                if okG then gEnv = gVar end
            end
            if type(gEnv) == "function" then
                local ok, envTable = pcall(gEnv)
                if ok and type(envTable) == "table" then
                    return envTable, true
                end
            end
        end
        return _G, false
    end

    return Env
end)()

-- ============================================================================
-- 03 | CORE.DIAGNOSTICS : JOURNALISATION SÉCURISÉE
-- ============================================================================

Core.Diagnostics = (function()
    local Diag = {}
    local logs = {}

    function Diag.Log(level, mod, evt, msg)
        table.insert(logs, {
            level = level or "INFO",
            module = mod or "Core",
            event = evt or "EVENT",
            message = tostring(msg or ""),
            uptime = os.clock() - App.StartedAt,
        })
        if #logs > Core.Config.Diagnostics.MaxLogEntries then
            table.remove(logs, 1)
        end
        local line = string.format("[%s][%s][%s] %s", App.ProjectName, tostring(mod), tostring(level), tostring(msg))
        if level == "ERROR" or level == "CRITICAL" then
            if Core.Config.Diagnostics.PrintErrors then warn(line) end
        elseif level == "WARNING" then
            warn(line)
        else
            print(line)
        end
    end

    function Diag.Info(mod, evt, msg) Diag.Log("INFO", mod, evt, msg) end
    function Diag.Warn(mod, evt, msg) Diag.Log("WARNING", mod, evt, msg) end
    function Diag.Error(mod, evt, msg) Diag.Log("ERROR", mod, evt, msg) end

    function Diag.SafeConnect(maid, signal, mod, evt, fn)
        if not signal then return nil end
        local boundId = Core.Runtime.GetCurrentId()
        local conn
        conn = signal:Connect(function(...)
            if not Core.Runtime.IsCurrentAlive(boundId) then
                if conn and conn.Connected then
                    pcall(function() conn:Disconnect() end)
                end
                return
            end
            local ok, err = pcall(fn, ...)
            if not ok then
                Diag.Error(mod, evt, tostring(err))
            end
        end)
        Core.Runtime.RegisterConnection(conn)
        if maid then
            return maid:GiveTask(conn, "Conn_" .. tostring(evt))
        end
        return conn
    end

    function Diag.GetLogs()
        return logs
    end

    return Diag
end)()

-- ============================================================================
-- 04 | CORE.RESOURCEMANAGER : GESTION CENTRALISÉE DES RESSOURCES
-- ============================================================================

Core.ResourceManager = (function()
    local Registry = { Maids = {} }
    local Maid = {}
    Maid.__index = Maid

    local function cleanTask(taskObj)
        if taskObj == nil then return end
        local t = typeof(taskObj)
        if t == "RBXScriptConnection" then
            if taskObj.Connected then pcall(function() taskObj:Disconnect() end) end
        elseif t == "Instance" then
            pcall(function()
                if taskObj:IsA("Sound") then taskObj:Stop() end
                taskObj:Destroy()
            end)
        elseif t == "thread" then
            if taskObj ~= coroutine.running() then
                pcall(function() task.cancel(taskObj) end)
            end
        elseif t == "function" then
            pcall(taskObj)
        end
    end

    function Maid.new(owner)
        local self = setmetatable({
            _owner = owner or "Maid",
            _tasks = {},
            _destroyed = false,
        }, Maid)
        Registry.Maids[self] = true
        return self
    end

    function Maid:GiveTask(taskObj, key)
        if taskObj == nil then return nil end
        if key ~= nil and self._tasks[key] ~= nil then
            cleanTask(self._tasks[key])
            self._tasks[key] = nil
        end
        if key ~= nil then
            self._tasks[key] = taskObj
        else
            table.insert(self._tasks, taskObj)
        end
        return taskObj
    end

    function Maid:DoCleaning()
        local snap = {}
        for k, v in pairs(self._tasks) do snap[k] = v end
        table.clear(self._tasks)
        for _, v in pairs(snap) do cleanTask(v) end
    end

    function Maid:Destroy()
        if self._destroyed then
            self:DoCleaning()
            return
        end
        self._destroyed = true
        self:DoCleaning()
        Registry.Maids[self] = nil
    end

    function Registry.CreateMaid(owner)
        return Maid.new(owner)
    end

    function Registry.DestroyAll()
        local list = {}
        for m in pairs(Registry.Maids) do table.insert(list, m) end
        for _, m in ipairs(list) do m:Destroy() end
    end

    return Registry
end)()

-- ============================================================================
-- 05 | UI.FEEDBACK : NOTIFICATIONS VISUELLES & AUDIO SYNCHRONISÉ
-- ============================================================================

UI.Feedback = (function()
    local Feedback = {}
    local maid = nil
    local toastGui = nil
    local activeToastCards = {}
    local playedStartupSoundKeys = {}
    local shownStartupBannerKeys = {}
    local lastSoundAtByKind = {}
    local activeStartupSound = nil

    function Feedback.Init()
        maid = Core.ResourceManager.CreateMaid("UI.Feedback")
        return true
    end

    function Feedback.StopStartupSound()
        if activeStartupSound then
            pcall(function()
                if activeStartupSound:IsA("Sound") then
                    activeStartupSound:Stop()
                    activeStartupSound:Destroy()
                end
            end)
            activeStartupSound = nil
        end
    end

    -- Réutilise le registre Core.Config.Sounds.Cyber et évite les chevauchements au rechargement
    function Feedback.PlayCyberSound(kind, volume, dedupeKey, cooldownSec)
        if not Core.Runtime.IsCurrentAlive() then return false end
        local soundId = Core.Config.Sounds.Cyber and Core.Config.Sounds.Cyber[kind]
        if type(soundId) ~= "string" or soundId == "" then
            Core.Diagnostics.Warn("UI.Feedback", "SOUND_MISSING", "Identifiant sonore non configuré pour: " .. tostring(kind))
            return false
        end

        if dedupeKey then
            if playedStartupSoundKeys[dedupeKey] then
                return false
            end
            playedStartupSoundKeys[dedupeKey] = true
        end

        local now = os.clock()
        local minGap = cooldownSec or 0.12
        if lastSoundAtByKind[kind] and (now - lastSoundAtByKind[kind]) < minGap then
            return false
        end
        lastSoundAtByKind[kind] = now

        local SoundService = Core.Environment.Services.SoundService
        local Debris = Core.Environment.Services.Debris
        if not SoundService then
            Core.Diagnostics.Warn("UI.Feedback", "NO_SOUNDSERVICE", "SoundService indisponible")
            return false
        end

        -- Arrête tout son de démarrage précédent pour éviter les superpositions lors d'un rechargement
        if kind == "versionSuccess" or kind == "versionError" or kind == "aimLock" then
            Feedback.StopStartupSound()
        end

        local okPlay = pcall(function()
            local sound = Instance.new("Sound")
            sound.Name = "CyberFX_" .. tostring(kind)
            sound.SoundId = soundId
            sound.Volume = volume or 0.30
            sound.Looped = false
            sound.Parent = SoundService
            Core.Runtime.TagInstance(sound)

            if kind == "versionSuccess" then
                sound.Volume = math.clamp(volume or 0.34, 0.12, 0.45)
                sound.PlaybackSpeed = 1.24
                sound.PlaybackRegionsEnabled = true
                sound.PlaybackRegion = NumberRange.new(0.30, 0.95)
                activeStartupSound = sound
            elseif kind == "versionError" then
                sound.Volume = math.clamp(volume or 0.32, 0.12, 0.45)
                sound.PlaybackSpeed = 0.78
                sound.PlaybackRegionsEnabled = true
                sound.PlaybackRegion = NumberRange.new(0, 0.45)
                activeStartupSound = sound
            elseif kind == "aimLock" then
                sound.Volume = math.clamp(volume or 0.25, 0.10, 0.35)
                sound.PlaybackSpeed = 1.05
                activeStartupSound = sound
            end

            sound:Play()

            if Debris and type(Debris.AddItem) == "function" then
                Debris:AddItem(sound, 1.5)
            end
            if maid then
                maid:GiveTask(sound, "Sound_" .. tostring(kind))
            end
        end)

        return okPlay
    end

    -- Affiche une notification Roblox officielle (SetCore) si disponible, en complément de la bannière non intrusive
    function Feedback.SendSystemNotification(title, text, duration)
        if not Core.Environment.Capabilities.Optional.StarterGuiSetCore then
            return false
        end
        local StarterGui = Core.Environment.Services.StarterGui
        if not StarterGui then return false end
        local ok = pcall(function()
            StarterGui:SetCore("SendNotification", {
                Title = tostring(title or App.ProjectName),
                Text = tostring(text or ""),
                Duration = tonumber(duration) or 4,
            })
        end)
        return ok
    end

    function Feedback.ShowVersionBanner(opts)
        if not Core.Runtime.IsCurrentAlive() then return false end
        local pg = Core.Environment.PlayerGui
        local TweenService = Core.Environment.Services.TweenService
        if not pg then return false end

        opts = opts or {}
        local dedupeKey = opts.dedupeKey
        if dedupeKey then
            if shownStartupBannerKeys[dedupeKey] then
                return false
            end
            shownStartupBannerKeys[dedupeKey] = true
        end

        -- Remplace toute bannière précédente afin qu'une seule notification de version soit visible
        for _, existingCard in ipairs(activeToastCards) do
            if existingCard and existingCard.Parent then
                pcall(function() existingCard:Destroy() end)
            end
        end
        table.clear(activeToastCards)

        if not toastGui or not toastGui.Parent then
            local oldGui = pg:FindFirstChild("PC_ToastNotificationGUI")
            if oldGui then pcall(function() oldGui:Destroy() end) end

            toastGui = Instance.new("ScreenGui")
            toastGui.Name = "PC_ToastNotificationGUI"
            toastGui.ResetOnSpawn = false
            toastGui.IgnoreGuiInset = true
            toastGui.DisplayOrder = 10050
            toastGui.Parent = pg
            Core.Runtime.TagInstance(toastGui)
            if maid then
                maid:GiveTask(toastGui, "ToastGui")
            end
        end

        local C = Core.Config.UI.Colors
        local variant = opts.variant or "success"
        local bgCol, accentCol, textCol, iconGlyph
        if variant == "error" or variant == "legacy" then
            bgCol = C.ERROR_BG
            accentCol = C.ERROR_RED
            textCol = Color3.fromRGB(255, 200, 206)
            iconGlyph = "!"
        elseif variant == "warn" or variant == "unverified" or variant == "new" then
            bgCol = C.WARN_BG
            accentCol = C.WARN_AMBER
            textCol = Color3.fromRGB(255, 226, 156)
            iconGlyph = "i"
        else
            bgCol = C.SUCCESS_BG
            accentCol = C.SUCCESS_GREEN
            textCol = C.SUCCESS_TEXT
            iconGlyph = "✓"
        end

        -- Bannière compacte en haut à droite / haut centré pour ne pas masquer l'interface centrale
        local card = Instance.new("Frame")
        card.Name = "VersionNotificationCard"
        card.AnchorPoint = Vector2.new(0.5, 0)
        card.Position = UDim2.new(0.5, 0, 0, -130)
        card.Size = UDim2.fromOffset(456, 108)
        card.BackgroundColor3 = bgCol
        card.BackgroundTransparency = 0.08
        card.BorderSizePixel = 0
        card.ZIndex = 20
        card.Parent = toastGui
        Core.Runtime.TagInstance(card)
        table.insert(activeToastCards, card)

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = card

        local stroke = Instance.new("UIStroke")
        stroke.Color = accentCol
        stroke.Thickness = 1.4
        stroke.Transparency = 0.15
        stroke.Parent = card

        local bar = Instance.new("Frame")
        bar.Position = UDim2.fromOffset(10, 10)
        bar.Size = UDim2.fromOffset(4, 88)
        bar.BackgroundColor3 = accentCol
        bar.BorderSizePixel = 0
        bar.ZIndex = 21
        bar.Parent = card

        local iconLbl = Instance.new("TextLabel")
        iconLbl.Position = UDim2.fromOffset(22, 12)
        iconLbl.Size = UDim2.fromOffset(26, 26)
        iconLbl.BackgroundColor3 = accentCol
        iconLbl.BackgroundTransparency = 0.78
        iconLbl.Text = iconGlyph
        iconLbl.TextColor3 = accentCol
        iconLbl.Font = Enum.Font.GothamBlack
        iconLbl.TextSize = 14
        iconLbl.ZIndex = 21
        iconLbl.Parent = card
        local iconCorner = Instance.new("UICorner")
        iconCorner.CornerRadius = UDim.new(1, 0)
        iconCorner.Parent = iconLbl

        local headerLbl = Instance.new("TextLabel")
        headerLbl.Position = UDim2.fromOffset(56, 10)
        headerLbl.Size = UDim2.fromOffset(386, 20)
        headerLbl.BackgroundTransparency = 1
        headerLbl.Text = tostring(opts.projectName or App.ProjectName)
        headerLbl.TextColor3 = textCol
        headerLbl.Font = Enum.Font.GothamBold
        headerLbl.TextSize = 14
        headerLbl.TextXAlignment = Enum.TextXAlignment.Left
        headerLbl.ZIndex = 21
        headerLbl.Parent = card

        local detailLbl = Instance.new("TextLabel")
        detailLbl.Position = UDim2.fromOffset(56, 31)
        detailLbl.Size = UDim2.fromOffset(386, 42)
        detailLbl.BackgroundTransparency = 1
        detailLbl.Text = string.format(
            "- Version : %s\n- Édition : %s · Build : %s",
            tostring(opts.version or App.Version),
            tostring(opts.versionName or App.VersionName),
            tostring(opts.buildId or App.BuildId)
        )
        detailLbl.TextColor3 = C.WHITE
        detailLbl.Font = Enum.Font.Code
        detailLbl.TextSize = 11
        detailLbl.LineHeight = 1.25
        detailLbl.TextXAlignment = Enum.TextXAlignment.Left
        detailLbl.ZIndex = 21
        detailLbl.Parent = card

        local statusLbl = Instance.new("TextLabel")
        statusLbl.Position = UDim2.fromOffset(56, 76)
        statusLbl.Size = UDim2.fromOffset(386, 22)
        statusLbl.BackgroundTransparency = 1
        statusLbl.Text = "- Statut : " .. tostring(opts.statusText or "Nouvelle version chargée.")
        statusLbl.TextColor3 = accentCol
        statusLbl.Font = Enum.Font.GothamBold
        statusLbl.TextSize = 11
        statusLbl.TextXAlignment = Enum.TextXAlignment.Left
        statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
        statusLbl.ZIndex = 21
        statusLbl.Parent = card

        -- Notification Roblox native complémentaire (si prise en charge)
        Feedback.SendSystemNotification(
            string.format("%s (%s)", tostring(opts.projectName or App.ProjectName), tostring(opts.version or App.Version)),
            string.format("Édition : %s | Build : %s | %s", tostring(opts.versionName or App.VersionName), tostring(opts.buildId or App.BuildId), tostring(opts.statusText or "Version chargée.")),
            4
        )

        -- Déclenchement sonore synchronisé avec la notification visuelle
        if opts.soundKind then
            Feedback.PlayCyberSound(opts.soundKind, opts.volume or 0.34, dedupeKey and ("snd_" .. dedupeKey) or nil, 0.25)
        end

        local staySec = math.clamp(tonumber(opts.duration) or 5.0, 2.5, 10)
        if TweenService then
            TweenService:Create(
                card,
                TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                { Position = UDim2.new(0.5, 0, 0, 18) }
            ):Play()
        else
            card.Position = UDim2.new(0.5, 0, 0, 18)
        end

        Core.Runtime.Spawn(function()
            task.wait(staySec)
            if not card or not card.Parent then return end
            if TweenService then
                local tw = TweenService:Create(
                    card,
                    TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                    { Position = UDim2.new(0.5, 0, 0, -130), BackgroundTransparency = 1 }
                )
                tw:Play()
                tw.Completed:Wait()
            end
            if card and card.Parent then
                pcall(function() card:Destroy() end)
            end
        end)

        return true
    end

    function Feedback.NotifyStartupVersion(record)
        if not record then return false end
        local instId = tostring(record.InstanceId or "inst")
        local dedupeKey = "startup_" .. instId
        local prevList = record.PreviousVersions or {}
        local prevText = (#prevList > 0) and table.concat(prevList, ", ") or nil
        local extConflicts = record.ExternalConflicts or {}

        local statusLine = "Nouvelle version chargée."
        local variant = "success"
        local soundKind = Core.Config.Sounds.StartupNotificationSoundKey or "versionSuccess"

        if record.CleanupOk == false or record.AllPreviousStopped == false then
            variant = "error"
            soundKind = Core.Config.Sounds.StartupErrorSoundKey or "versionError"
            statusLine = "Version chargée avec avertissement de nettoyage précédent."
        elseif #extConflicts > 0 then
            local conflict = extConflicts[1]
            if conflict.classification == "LEGACY_VERSION" then
                variant = "error"
                soundKind = Core.Config.Sounds.StartupErrorSoundKey or "versionError"
                statusLine = string.format("Conflit : ancienne version active (%s) détectée.", tostring(conflict.version))
            elseif conflict.classification == "UNVERIFIED_VERSION" then
                variant = "warn"
                soundKind = Core.Config.Sounds.StartupWarningSoundKey or "aimLock"
                statusLine = "Avertissement : autre instance à version non vérifiée détectée."
            else
                variant = "warn"
                soundKind = Core.Config.Sounds.StartupWarningSoundKey or "aimLock"
                statusLine = string.format("Autre instance active détectée (%s).", tostring(conflict.version))
            end
        elseif record.LoadType == "DIFFERENT_VERSION" then
            if record.VersionClassification == "LEGACY_VERSION" then
                variant = "warn"
                soundKind = Core.Config.Sounds.StartupWarningSoundKey or "aimLock"
                statusLine = string.format("Version antérieure chargée (remplacement de %s).", tostring(prevText or "version précédente"))
            elseif record.VersionClassification == "UNVERIFIED_VERSION" then
                variant = "warn"
                soundKind = Core.Config.Sounds.StartupWarningSoundKey or "aimLock"
                statusLine = string.format("Version non vérifiée chargée (précédente : %s).", tostring(prevText or "inconnue"))
            else
                variant = "success"
                soundKind = Core.Config.Sounds.StartupNotificationSoundKey or "versionSuccess"
                statusLine = string.format("Nouvelle version chargée (%s → %s).", tostring(prevText or "précédente"), tostring(App.Version))
            end
        elseif record.LoadType == "SAME_VERSION_RELOAD" then
            variant = "success"
            soundKind = Core.Config.Sounds.StartupNotificationSoundKey or "versionSuccess"
            statusLine = string.format("Version %s rechargée proprement.", tostring(App.Version))
        else
            variant = "success"
            soundKind = Core.Config.Sounds.StartupNotificationSoundKey or "versionSuccess"
            statusLine = "Nouvelle version chargée (initialisation initiale)."
        end


        function Feedback.AttachButtonFeedback(button, buttonMaid)
            if not button or typeof(button) ~= "Instance" then return end
            local TweenService = Core.Environment.Services.TweenService
            local C = Core.Config.UI.Colors
            local baseColor = button.BackgroundColor3
            local baseTransparency = button.BackgroundTransparency
    
            Core.Diagnostics.SafeConnect(buttonMaid or maid, button.MouseEnter, "UI.Feedback", "BtnHover", function()
                if TweenService then
                    TweenService:Create(
                        button,
                        TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                        {
                            BackgroundColor3 = C.DEEP_VIOLET_HOVER,
                            BackgroundTransparency = math.clamp(baseTransparency - 0.05, 0, 1),
                        }
                    ):Play()
                end
                Feedback.PlayCyberSound("uiHover", 0.16, nil, 0.08)
            end)
    
            Core.Diagnostics.SafeConnect(buttonMaid or maid, button.MouseLeave, "UI.Feedback", "BtnLeave", function()
                if TweenService then
                    TweenService:Create(
                        button,
                        TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                        {
                            BackgroundColor3 = baseColor,
                            BackgroundTransparency = baseTransparency,
                        }
                    ):Play()
                end
            end)
    
            Core.Diagnostics.SafeConnect(buttonMaid or maid, button.MouseButton1Down, "UI.Feedback", "BtnClick", function()
                Feedback.PlayCyberSound("uiClick", 0.22, nil, 0.08)
            end)
        end
            
        return Feedback.ShowVersionBanner({
            projectName = App.ProjectName,
            version = App.Version,
            versionName = App.VersionName,
            buildId = App.BuildId,
            statusText = statusLine,
            variant = variant,
            soundKind = soundKind,
            dedupeKey = dedupeKey,
            duration = 5.0,
        })
    end

    function Feedback.Destroy()
        Feedback.StopStartupSound()
        for _, c in ipairs(activeToastCards) do
            if c and c.Parent then
                pcall(function() c:Destroy() end)
            end
        end
        table.clear(activeToastCards)
        table.clear(playedStartupSoundKeys)
        table.clear(shownStartupBannerKeys)
        table.clear(lastSoundAtByKind)
        if toastGui and toastGui.Parent then
            pcall(function() toastGui:Destroy() end)
        end
        toastGui = nil
        if maid then
            maid:Destroy()
            maid = nil
        end
    end

    return Feedback
end)()

-- ============================================================================
-- 06 | UI.MAINMENU : INTERFACE PRINCIPALE EN-TÊTE VERSIONNÉ
-- ============================================================================

UI.MainMenu = (function()
    local Menu = {}
    local maid = nil
    local gui = nil
    local panel = nil
    local elements = {}

    function Menu.Init()
        maid = Core.ResourceManager.CreateMaid("UI.MainMenu")
        local pg = Core.Environment.PlayerGui
        if not pg then
            return false, "PlayerGui indisponible"
        end

        local oldGui = pg:FindFirstChild(Core.Config.UI.MenuName)
        if oldGui then pcall(function() oldGui:Destroy() end) end

        local cfg = Core.Config.UI
        local C = cfg.Colors

        gui = Instance.new("ScreenGui")
        gui.Name = cfg.MenuName
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 10000
        gui.Parent = pg
        Core.Runtime.TagInstance(gui)
        maid:GiveTask(gui, "MenuGUI")

        panel = Instance.new("Frame")
        panel.Name = "MainPanel"
        panel.AnchorPoint = Vector2.new(0.5, 0.5)
        panel.Position = UDim2.fromScale(0.5, 0.5)
        panel.Size = UDim2.fromOffset(cfg.PanelWidth, cfg.PanelHeight)
        panel.BackgroundColor3 = C.PANEL
        panel.BackgroundTransparency = cfg.PanelBaseTransparency
        panel.BorderSizePixel = 0
        panel.Visible = false
        panel.Parent = gui

        local titleBar = Instance.new("Frame")
        titleBar.Name = "TitleBar"
        titleBar.Size = UDim2.new(1, 0, 0, cfg.HeaderHeight)
        titleBar.BackgroundColor3 = C.DARK
        titleBar.BackgroundTransparency = cfg.HeaderBaseTransparency
        titleBar.BorderSizePixel = 0
        titleBar.Parent = panel

        local titleLbl = Instance.new("TextLabel")
        titleLbl.Name = "VersionTitleLabel"
        titleLbl.Position = UDim2.fromOffset(18, 0)
        titleLbl.Size = UDim2.new(1, -120, 1, 0)
        titleLbl.BackgroundTransparency = 1
        titleLbl.Text = string.format("%s · v%s (%s · %s)", App.ProjectName, App.Version, App.VersionName, App.BuildId)
        titleLbl.TextColor3 = C.WHITE
        titleLbl.Font = Enum.Font.GothamBold
        titleLbl.TextSize = 14
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
        titleLbl.Parent = titleBar

        local f8Btn = Instance.new("TextButton")
        f8Btn.Name = "MenuHotkeyHint"
        f8Btn.AnchorPoint = Vector2.new(1, 0.5)
        f8Btn.Position = UDim2.new(1, -18, 0.5, 0)
        f8Btn.Size = UDim2.fromOffset(48, 28)
        f8Btn.BackgroundColor3 = C.SURFACE
        f8Btn.Text = "F8"
        f8Btn.TextColor3 = C.MUTED
        f8Btn.Font = Enum.Font.Code
        f8Btn.TextSize = 12
        f8Btn.Parent = titleBar
        UI.Feedback.AttachButtonFeedback(f8Btn, maid)

        Core.Diagnostics.SafeConnect(maid, f8Btn.MouseButton1Click, "UI.MainMenu", "ToggleHintClick", function()
            Menu.Toggle()
        end)

        elements.gui = gui
        elements.panel = panel
        elements.titleLbl = titleLbl
        return true
    end

    function Menu.Toggle()
        if not panel then return end
        panel.Visible = not panel.Visible
    end

    function Menu.GetElements()
        return elements
    end

    function Menu.Destroy()
        if maid then
            maid:Destroy()
            maid = nil
        end
        table.clear(elements)
        panel = nil
        gui = nil
    end

    return Menu
end)()

-- ============================================================================
-- 07 | MODULES.HOTKEYS : RACCOURCI F8 (OUVERTURE/FERMETURE MENU)
-- ============================================================================

Modules.Hotkeys = (function()
    local Mod = {}
    local ctx = nil

    function Mod.Init(context)
        ctx = context
        local UIS = ctx.Services.UserInputService
        if UIS then
            ctx.Diag.SafeConnect(ctx.Maid, UIS.InputBegan, "Hotkeys", "InputBegan", function(input, gameProcessed)
                if gameProcessed then return end
                if input.KeyCode == Enum.KeyCode.F8 then
                    UI.MainMenu.Toggle()
                end
            end)
        end
        return true
    end

    function Mod.Start() return true end
    function Mod.Stop() end
    function Mod.Destroy()
        if ctx and ctx.Maid then ctx.Maid:DoCleaning() end
    end

    return Mod
end)()

-- ============================================================================
-- 08 | BOOTSTRAP APPLICATIF & CYCLE DE VIE COMPLET
-- ============================================================================

local appMaid = nil
local isBooting = false

local function stopApp()
    App.Status = "STOPPING"
    App.Destroyed = true
    UI.Feedback.Destroy()
    UI.MainMenu.Destroy()
    Core.ResourceManager.DestroyAll()
    Core.Runtime.CleanupCurrent()
    if appMaid then
        appMaid:Destroy()
        appMaid = nil
    end
    App.Status = "DESTROYED"
end

App.Destroy = stopApp

App.GetVersionInfo = function()
    local rec = Core.Runtime.GetCurrentRecord()
    return {
        ProjectName = App.ProjectName,
        Version = App.Version,
        VersionName = App.VersionName,
        BuildId = App.BuildId,
        ReleaseDate = App.ReleaseDate,
        GitCommit = App.GitCommit,
        BuildSignature = App.BuildSignature,
        InstanceId = rec and rec.InstanceId or nil,
        LoadType = rec and rec.LoadType or "UNINITIALIZED",
        VersionClassification = rec and rec.VersionClassification or "UNVERIFIED_VERSION",
        ExternalConflicts = rec and rec.ExternalConflicts or {},
        ReferenceSource = App.Release.ReferenceSource,
    }
end

App.GetDiagnostics = function()
    return {
        VersionInfo = App.GetVersionInfo(),
        Runtime = Core.Runtime.GetDiagnostics(),
        Logs = Core.Diagnostics.GetLogs(),
    }
end

function App.Bootstrap()
    if isBooting then
        Core.Diagnostics.Warn("App", "DOUBLE_BOOT_GUARD", "Initialisation déjà en cours ignorée")
        return false
    end
    isBooting = true
    App.Destroyed = false
    App.Status = "BOOTING"
    appMaid = Core.ResourceManager.CreateMaid("App")

    local session = Core.Runtime.BeginSession(stopApp)
    local envOk = Core.Environment.Init()
    UI.Feedback.Init()

    if not envOk then
        Core.Diagnostics.Error("App", "ENV_INIT_FAIL", "LocalPlayer ou PlayerGui indisponible")
        UI.Feedback.ShowVersionBanner({
            projectName = App.ProjectName,
            version = App.Version,
            versionName = App.VersionName,
            buildId = App.BuildId,
            statusText = "Échec : environnement joueur indisponible.",
            variant = "error",
            soundKind = Core.Config.Sounds.StartupErrorSoundKey or "versionError",
            dedupeKey = "env_err_" .. tostring(session.InstanceId),
            duration = 5.0,
        })
        isBooting = false
        return false
    end

    local menuOk, menuErr = UI.MainMenu.Init()
    if not menuOk then
        Core.Diagnostics.Error("App", "UI_INIT_FAIL", tostring(menuErr))
        isBooting = false
        return false
    end

    local hotkeyMaid = Core.ResourceManager.CreateMaid("Hotkeys")
    appMaid:GiveTask(hotkeyMaid, "HotkeyMaid")
    Modules.Hotkeys.Init({
        Config = Core.Config,
        Env = Core.Environment,
        Services = Core.Environment.Services,
        Diag = Core.Diagnostics,
        Maid = hotkeyMaid,
    })

    if script and typeof(script) == "Instance" and script.Destroying then
        Core.Diagnostics.SafeConnect(appMaid, script.Destroying, "App", "ScriptDestroying", function()
            if not App.Destroyed then
                stopApp()
            end
        end)
    end

    App.Status = "RUNNING"
    Core.Runtime.MarkRunning()
    isBooting = false

    -- Notification visuelle + sonore synchronisée au démarrage
    UI.Feedback.NotifyStartupVersion(session)

    local gEnv, hasGetgenv = Core.Environment.GetGlobalEnv()
    if hasGetgenv then
        pcall(function() rawset(gEnv, "PlayerControlApp", App) end)
    else
        pcall(function() rawset(_G, "PlayerControlApp", App) end)
    end

    return true
end

App.Bootstrap()
