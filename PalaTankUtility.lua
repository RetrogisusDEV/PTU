local PTU = {
    moverHabilitado = true,
    modoBG = false,
    ocultoManual = false,
    filas = {},
    estadoAlerta = {},
    iconCache = {},
}

local SPELLS = {
    SACRIFICIO = "Mano de sacrificio",
    DEFENSA    = "Defensa recta",
    SALVACION  = "Mano de salvación",
    LIBERTAD   = "Mano de libertad",
    PROTECCION = "Mano de protección",
}

local HABILIDADES_NORMAL = {
    { key = "sac",  nombre = SPELLS.SACRIFICIO, r = 0.95, g = 0.15, b = 0.15 },
    { key = "def",  nombre = SPELLS.DEFENSA,    r = 0.95, g = 0.45, b = 0.05 },
    { key = "salv", nombre = SPELLS.SALVACION,  r = 0.95, g = 0.80, b = 0.10 },
}

local HABILIDADES_BG = {
    { key = "sac",  nombre = SPELLS.SACRIFICIO, r = 0.95, g = 0.15, b = 0.15 },
    { key = "lib",  nombre = SPELLS.LIBERTAD,   r = 0.20, g = 0.85, b = 0.55 },
    { key = "prot", nombre = SPELLS.PROTECCION, r = 0.25, g = 0.65, b = 0.95 },
}

local DEBUFF_SNARE_PATTERNS = {
    "raíz", "enred", "ralent", "escarcha", "red", "trampa", "hielo", "nova",
}

local function ObtenerHabilidadesActivas()
    return PTU.modoBG and HABILIDADES_BG or HABILIDADES_NORMAL
end

local function ObtenerIconoSpell(spellName)
    if PTU.iconCache[spellName] then
        return PTU.iconCache[spellName]
    end
    local _, _, path = GetSpellInfo(spellName)
    local resolved = path or "Interface\\Icons\\INV_Misc_QuestionMark"
    if path then
        PTU.iconCache[spellName] = resolved
    end
    return resolved
end

-- Ventana principal
local frame = CreateFrame("Frame", "PalaTankUtilityFrame", UIParent)
frame:SetSize(232, 156)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, -150)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", function(self)
    if PTU.moverHabilitado then
        self:StartMoving()
    end
end)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
end)

local bg = frame:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints(true)
bg:SetTexture(0, 0, 0, 0.78)

-- Contenedor de alertas
local alertaBox = CreateFrame("Frame", "PalaTankUtilityAlertas", UIParent)
alertaBox:SetSize(232, 82)
alertaBox:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 145)

local function AplicarVisibilidadVentana()
    if PTU.ocultoManual then
        frame:Hide()
        alertaBox:Hide()
    else
        frame:Show()
        alertaBox:Show()
    end
end

local function InicializarDB()
    if type(PalaTankUtilityDB) ~= "table" then
        PalaTankUtilityDB = {}
    end
    if PalaTankUtilityDB.modoBG == nil then
        PalaTankUtilityDB.modoBG = false
    end
    if PalaTankUtilityDB.ocultoManual == nil then
        PalaTankUtilityDB.ocultoManual = false
    end
    PTU.modoBG = PalaTankUtilityDB.modoBG
    PTU.ocultoManual = PalaTankUtilityDB.ocultoManual
end

local function GuardarDB()
    if type(PalaTankUtilityDB) ~= "table" then
        PalaTankUtilityDB = {}
    end
    PalaTankUtilityDB.modoBG = PTU.modoBG
    PalaTankUtilityDB.ocultoManual = PTU.ocultoManual
end

local function CrearBordeVisible(btn)
    local t = 2
    local partes = {
        btn:CreateTexture(nil, "OVERLAY"), -- top
        btn:CreateTexture(nil, "OVERLAY"), -- bot
        btn:CreateTexture(nil, "OVERLAY"), -- left
        btn:CreateTexture(nil, "OVERLAY"), -- right
    }

    partes[1]:SetHeight(t)
    partes[1]:SetPoint("BOTTOMLEFT", btn, "TOPLEFT", -t, 0)
    partes[1]:SetPoint("BOTTOMRIGHT", btn, "TOPRIGHT", t, 0)

    partes[2]:SetHeight(t)
    partes[2]:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", -t, 0)
    partes[2]:SetPoint("TOPRIGHT", btn, "BOTTOMRIGHT", t, 0)

    partes[3]:SetWidth(t)
    partes[3]:SetPoint("TOPRIGHT", btn, "TOPLEFT", 0, t)
    partes[3]:SetPoint("BOTTOMRIGHT", btn, "BOTTOMLEFT", 0, -t)

    partes[4]:SetWidth(t)
    partes[4]:SetPoint("TOPLEFT", btn, "TOPRIGHT", 0, t)
    partes[4]:SetPoint("BOTTOMLEFT", btn, "BOTTOMRIGHT", 0, -t)

    btn.SetBorderColor = function(_, r, g, b, a)
        for _, tex in ipairs(partes) do
            tex:SetTexture(r, g, b, a or 1)
        end
    end
    btn:SetBorderColor(0.15, 0.15, 0.18, 0.9)
end

local function CrearRectanguloVertical(parent)
    local rect = CreateFrame("Frame", nil, parent)
    rect:SetSize(18, 34)
    rect:SetPoint("CENTER", parent, "CENTER", 0, 0)
    rect:SetFrameLevel(parent:GetFrameLevel())

    local tex = rect:CreateTexture(nil, "BACKGROUND")
    tex:SetAllPoints(true)
    tex:SetTexture(1, 1, 1, 1)

    rect.SetColor = function(_, r, g, b, a)
        tex:SetTexture(r, g, b, a)
    end
    rect:Hide()
    return rect
end

-- Construcción de matriz party1..party4
for p = 1, 4 do
    local unit = "party" .. p
    PTU.filas[p] = { botones = {} }
    PTU.estadoAlerta[p] = { sac = false, def = false, salv = false, lib = false, prot = false }

    local nombreTxt = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    nombreTxt:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -16 - ((p - 1) * 35))
    nombreTxt:SetWidth(82)
    nombreTxt:SetJustifyH("LEFT")
    nombreTxt:SetText(unit)
    PTU.filas[p].nombre = nombreTxt

    for h = 1, 3 do
        local btn = CreateFrame("Button", "PTU_P" .. p .. "_H" .. h, frame, "SecureActionButtonTemplate")
        btn:SetSize(28, 28)
        btn:SetPoint("TOPLEFT", frame, "TOPLEFT", 96 + ((h - 1) * 36), -10 - ((p - 1) * 35))
        btn:RegisterForClicks("AnyUp")
        btn:SetAttribute("type", "spell")
        btn:SetAttribute("unit", unit)

        btn.rect = CrearRectanguloVertical(btn)
        CrearBordeVisible(btn)

        local icon = btn:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints(true)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        btn.icon = icon

        local lbl = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("BOTTOM", btn, "BOTTOM", 0, -3)
        lbl:SetText("")
        btn.lbl = lbl

        PTU.filas[p].botones[h] = btn
    end
end

local function ApagarFila(p)
    local st = PTU.estadoAlerta[p]
    st.sac, st.def, st.salv, st.lib, st.prot = false, false, false, false, false

    for h = 1, 3 do
        local btn = PTU.filas[p].botones[h]
        btn.rect:Hide()
        btn:SetBorderColor(0.15, 0.15, 0.18, 0.9)
        btn.icon:SetDesaturated(false)
        btn.icon:SetVertexColor(0.65, 0.65, 0.65, 1)
        btn.lbl:SetText("")
    end
end

local function ConfigurarBotonesPorModo()
    if InCombatLockdown() then return end
    local lista = ObtenerHabilidadesActivas()
    frame:SetSize(232, 156)

    for p = 1, 4 do
        local unit = "party" .. p
        local existe = UnitExists(unit)
        for h = 1, 3 do
            local btn = PTU.filas[p].botones[h]
            local info = lista[h]
            btn:SetAttribute("spell", info.nombre)
            btn.icon:SetTexture(ObtenerIconoSpell(info.nombre))
            if existe then
                btn:Show()
            else
                btn.rect:Hide()
                btn:Hide()
            end
        end
    end
end

-- Menú contextual (clic derecho)
local menuFrame = CreateFrame("Frame", "PalaTankUtilityMenu", UIParent, "UIDropDownMenuTemplate")

local function InicializarMenu(self, level)
    local info = UIDropDownMenu_CreateInfo()
    info.text = "Mover ventana"
    info.checked = PTU.moverHabilitado
    info.func = function()
        PTU.moverHabilitado = not PTU.moverHabilitado
    end
    UIDropDownMenu_AddButton(info, level)

    info = UIDropDownMenu_CreateInfo()
    info.text = "Modo BG (Sacrif. / Libert. / Prot.)"
    info.checked = PTU.modoBG
    info.func = function()
        PTU.modoBG = not PTU.modoBG
        GuardarDB()
        ConfigurarBotonesPorModo()
    end
    UIDropDownMenu_AddButton(info, level)

    info = UIDropDownMenu_CreateInfo()
    info.text = "Ocultar ventana"
    info.checked = PTU.ocultoManual
    info.func = function()
        PTU.ocultoManual = not PTU.ocultoManual
        GuardarDB()
        AplicarVisibilidadVentana()
    end
    UIDropDownMenu_AddButton(info, level)

    info = UIDropDownMenu_CreateInfo()
    info.text = "Centrar ventana"
    info.notCheckable = true
    info.func = function()
        if not InCombatLockdown() then
            frame:ClearAllPoints()
            frame:SetPoint("CENTER", UIParent, "CENTER", 0, -150)
        end
    end
    UIDropDownMenu_AddButton(info, level)
end

frame:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" and not InCombatLockdown() then
        UIDropDownMenu_Initialize(menuFrame, InicializarMenu, "MENU")
        ToggleDropDownMenu(1, nil, menuFrame, "cursor", 0, 0)
    end
end)

-- Toasts de alerta
local function CrearToast(spellName, titulo, r, g, b)
    local row = CreateFrame("Frame", nil, alertaBox)
    row:SetSize(228, 36)

    local rBg = row:CreateTexture(nil, "BACKGROUND")
    rBg:SetAllPoints(true)
    rBg:SetTexture(0.06, 0.06, 0.08, 0.90)

    local accent = row:CreateTexture(nil, "BORDER")
    accent:SetSize(4, 36)
    accent:SetPoint("LEFT", row, "LEFT", 0, 0)
    accent:SetTexture(r, g, b, 1)

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(26, 26)
    icon:SetPoint("LEFT", accent, "RIGHT", 6, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetTexture(ObtenerIconoSpell(spellName))
    row.icon = icon
    row.spellName = spellName

    local tituloTxt = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    tituloTxt:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -1)
    tituloTxt:SetText(titulo)
    tituloTxt:SetTextColor(r, g, b, 1)

    local jugadorTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    jugadorTxt:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 8, 1)
    jugadorTxt:SetText("")

    row.jugadorTxt = jugadorTxt
    row.mostradoDesde = 0
    row.activo = false
    row:Hide()
    return row
end

local toastCritico = CrearToast(SPELLS.SACRIFICIO, "CRITICO", 0.95, 0.20, 0.20)
local toastPerdida = CrearToast(SPELLS.SALVACION, "PERDIDA", 0.95, 0.78, 0.15)

local function PosicionarToasts()
    local visibles = {}
    if toastCritico.activo then table.insert(visibles, toastCritico) end
    if toastPerdida.activo then table.insert(visibles, toastPerdida) end

    for idx, row in ipairs(visibles) do
        row:ClearAllPoints()
        row:SetPoint("TOP", alertaBox, "TOP", 0, -2 - ((idx - 1) * 40))
        row:Show()
    end

    if not toastCritico.activo then toastCritico:Hide() end
    if not toastPerdida.activo then toastPerdida:Hide() end
end

local function ActualizarEstadoToast(row, candidato, ahora)
    local holdMinimo = 0.80
    if candidato then
        row.jugadorTxt:SetText(candidato)
        if not row.activo then
            row.mostradoDesde = ahora
        end
        row.activo = true
    elseif row.activo and (ahora - row.mostradoDesde) < holdMinimo then
        row.activo = true
    else
        row.activo = false
    end
end

-- Evaluación de estado de unidad
local function ObtenerAmenazaMax(unit)
    local maxStatus, maxThreat = 0, 0
    for _, enemy in ipairs({ "target", "focus" }) do
        if UnitExists(enemy) and UnitCanAttack("player", enemy) then
            local _, status, threatPct = UnitDetailedThreatSituation(unit, enemy)
            status = status or 0
            threatPct = threatPct or 0
            if status > maxStatus then maxStatus = status end
            if threatPct > maxThreat then maxThreat = threatPct end
        end
    end
    return maxStatus, maxThreat
end

local function TieneRestriccionMovimiento(unit)
    for i = 1, 40 do
        local name = UnitDebuff(unit, i)
        if not name then break end
        local n = string.lower(name)
        for _, pat in ipairs(DEBUFF_SNARE_PATTERNS) do
            if string.find(n, pat, 1, true) then
                return true
            end
        end
    end
    return false
end

local function EstaEnCooldown(spellName)
    local start, duration = GetSpellCooldown(spellName)
    if start and duration and duration > 1.5 then
        local restante = (start + duration) - GetTime()
        if restante > 0 then
            return true, restante
        end
    end
    return false, 0
end

local function PintarBoton(btn, info, enCD, restante, activa, sinRango)
    if enCD then
        btn.rect:Hide()
        btn:SetBorderColor(0.15, 0.15, 0.18, 0.9)
        btn.icon:SetDesaturated(true)
        btn.icon:SetVertexColor(0.45, 0.45, 0.45, 1)
        btn.lbl:SetText(string.format("%.0fs", math.ceil(restante)))
    elseif activa then
        btn.icon:SetDesaturated(false)
        btn.rect:Show()
        if sinRango then
            btn.rect:SetColor(info.r * 0.6, info.g * 0.6, info.b * 0.6, 0.85)
            btn:SetBorderColor(info.r * 0.6, info.g * 0.6, info.b * 0.6, 0.95)
            btn.icon:SetVertexColor(0.75, 0.55, 0.55, 1)
            btn.lbl:SetText("!")
        else
            btn.rect:SetColor(info.r, info.g, info.b, 0.95)
            btn:SetBorderColor(info.r, info.g, info.b, 1)
            btn.icon:SetVertexColor(1, 1, 1, 1)
            btn.lbl:SetText("")
        end
    else
        btn.rect:Hide()
        btn:SetBorderColor(0.15, 0.15, 0.18, 0.9)
        btn.icon:SetDesaturated(false)
        btn.icon:SetVertexColor(0.65, 0.65, 0.65, 1)
        btn.lbl:SetText("")
    end
end

local function ActualizarGrupo()
    wipe(PTU.iconCache)
    toastCritico.icon:SetTexture(ObtenerIconoSpell(toastCritico.spellName))
    toastPerdida.icon:SetTexture(ObtenerIconoSpell(toastPerdida.spellName))
    ConfigurarBotonesPorModo()

    if InCombatLockdown() then return end
    for p = 1, 4 do
        local unit = "party" .. p
        if UnitExists(unit) then
            PTU.filas[p].nombre:SetText(UnitName(unit) or unit)
            PTU.filas[p].nombre:Show()
            for h = 1, 3 do PTU.filas[p].botones[h]:Show() end
        else
            PTU.filas[p].nombre:Hide()
            for h = 1, 3 do PTU.filas[p].botones[h]:Hide() end
            ApagarFila(p)
        end
    end
end

-- Bucle principal
local elapsedTotal = 0
frame:SetScript("OnUpdate", function(_, elapsed)
    elapsedTotal = elapsedTotal + elapsed
    if elapsedTotal < 0.20 then return end
    elapsedTotal = 0

    if PTU.ocultoManual then return end

    local ahora = GetTime()
    local peorHpPct = 1.0
    local candidatoCritico = nil
    local mayorAmenazaScore = -1
    local candidatoPerdida = nil

    local sacEnCD = EstaEnCooldown(SPELLS.SACRIFICIO)
    local salvEnCD = EstaEnCooldown(SPELLS.SALVACION)
    local lista = ObtenerHabilidadesActivas()

    for p = 1, 4 do
        local unit = "party" .. p
        if not UnitExists(unit) or UnitIsDeadOrGhost(unit) then
            ApagarFila(p)
        else
            local hpPct = UnitHealth(unit) / math.max(1, UnitHealthMax(unit))
            local status, threatPct = ObtenerAmenazaMax(unit)
            local st = PTU.estadoAlerta[p]

            st.sac = st.sac and (hpPct < 0.24) or (hpPct < 0.20)
            st.def = (status == 3)
            st.salv = st.salv and not (status < 2 and threatPct < 78) or (status == 2 or threatPct >= 85)
            st.lib = PTU.modoBG and TieneRestriccionMovimiento(unit) or false
            st.prot = false

            local condiciones = PTU.modoBG
                and { st.sac, st.lib, st.prot }
                or  { st.sac, st.def, st.salv }

            local sacEnRango = (IsSpellInRange(SPELLS.SACRIFICIO, unit) ~= 0)
            if st.sac and sacEnRango and not sacEnCD and hpPct < peorHpPct then
                peorHpPct = hpPct
                candidatoCritico = UnitName(unit) or unit
            end

            local salvEnRango = (IsSpellInRange(SPELLS.SALVACION, unit) ~= 0)
            local scoreAmenaza = (status * 1000) + threatPct
            if not PTU.modoBG and st.salv and salvEnRango and not salvEnCD and scoreAmenaza > mayorAmenazaScore then
                mayorAmenazaScore = scoreAmenaza
                candidatoPerdida = UnitName(unit) or unit
            end

            for h = 1, 3 do
                local info = lista[h]
                local btn = PTU.filas[p].botones[h]
                local enCD, restante = EstaEnCooldown(info.nombre)
                local sinRango = (IsSpellInRange(info.nombre, unit) == 0)
                PintarBoton(btn, info, enCD, restante, condiciones[h], sinRango)
            end
        end
    end

    ActualizarEstadoToast(toastCritico, candidatoCritico, ahora)
    ActualizarEstadoToast(toastPerdida, PTU.modoBG and nil or candidatoPerdida, ahora)
    PosicionarToasts()
end)

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PARTY_MEMBERS_CHANGED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "PalaTankUtility" then
        InicializarDB()
        AplicarVisibilidadVentana()
        ConfigurarBotonesPorModo()
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        AplicarVisibilidadVentana()
    end
    ActualizarGrupo()
end)

SLASH_PALATANKUTILITY1 = "/ptu"
SLASH_PALATANKUTILITY2 = "/tm"
SlashCmdList["PALATANKUTILITY"] = function(msg)
    msg = string.lower(string.trim(msg or ""))
    if msg == "bg" then
        PTU.modoBG = not PTU.modoBG
        GuardarDB()
        ConfigurarBotonesPorModo()
        return
    elseif msg == "hide" then
        PTU.ocultoManual = true
        GuardarDB()
        AplicarVisibilidadVentana()
        return
    elseif msg == "show" then
        PTU.ocultoManual = false
        GuardarDB()
        AplicarVisibilidadVentana()
        return
    end

    PTU.ocultoManual = not PTU.ocultoManual
    GuardarDB()
    AplicarVisibilidadVentana()
end
