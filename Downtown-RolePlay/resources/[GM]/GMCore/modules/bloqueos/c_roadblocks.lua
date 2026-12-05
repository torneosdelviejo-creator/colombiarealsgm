local screenW, screenH = guiGetScreenSize()
local sx, sy = screenW/1366, screenH/768

local roboto = dxCreateFont("modules/bloqueos/RobotoL.ttf", 9) or "default"
local robotoBold = dxCreateFont("modules/bloqueos/RobotoL.ttf", 11) or "default-bold"

local panelVisible = false

local currentTab = 1
local tabs = {
    "Crear",
    "Mis bloqueos"
}

local selectedRoadblock = 1
local myRoadblocks = {}

local drag = false
local dragX, dragY = 0,0

local panelX, panelY =
    screenW/2 - 150*sx,
    screenH/2 - 180*sy

local click = false

local roadblockID = {
    "978","3578","1422",
    "1434","1459","1423",
    "1228","1424",
    "1437"
}

local roadblockTypes = {
    "Desvio",
    "Barrera",
    "Valla x2",
    "Pequeña",
    "Valla",
    "Luz",
    "Cono",
    "Metalica",
    "Escalera"
}

local roadblockRot = {
    "180","0","0","0",
    "0","0","90","0",
    "0"
}

-------------------------------------------------
-- 🔥 OPEN
-------------------------------------------------
function enableRoadblockGUI()

    panelVisible = not panelVisible

    showCursor(panelVisible)

    if panelVisible then
        triggerServerEvent(
            "roadblock:requestList",
            localPlayer
        )
    end
end

addEvent(
    "enableRoadblockGUI",
    true
)

addEventHandler(
    "enableRoadblockGUI",
    root,
    enableRoadblockGUI
)

-------------------------------------------------
-- 🔥 UPDATE LIST
-------------------------------------------------
addEvent(
    "roadblock:updateList",
    true
)

addEventHandler(
    "roadblock:updateList",
    root,
    function(list)
        myRoadblocks = list or {}
    end
)

-------------------------------------------------
-- 🔥 CURSOR
-------------------------------------------------
function isCursorOver(x,y,w,h)

    if not isCursorShowing() then
        return false
    end

    local mx,my = getCursorPosition()

    mx = mx * screenW
    my = my * screenH

    return (
        mx >= x and mx <= x+w and
        my >= y and my <= y+h
    )
end

-------------------------------------------------
-- 🔥 DRAW
-------------------------------------------------
function rounded(x,y,w,h,c)

    dxDrawRectangle(x,y,w,h,c)
end

-------------------------------------------------
-- 🔥 DRAW ROUNDED
-------------------------------------------------
function dxDrawRoundedRectangle(x,y,w,h,color,radius)

    dxDrawRectangle(x + radius, y, w - radius * 2, h, color)
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, color)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, color)

    dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color)
    dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color)
    dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color)
    dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color)
end
-------------------------------------------------
-- 🔥 PREVIEW OBJECT
-------------------------------------------------
local previewObject = nil
local previewModel = nil
local previewRot = 0

-------------------------------------------------
-- 🔥 CREATE PREVIEW
-------------------------------------------------
function createPreviewObject(model, rot)

    if isElement(previewObject) then
        destroyElement(previewObject)
    end

    previewModel = model
    previewRot = rot or 0

    previewObject = createObject(
        model,
        0,
        0,
        0
    )

    setElementAlpha(previewObject, 170)
    setElementCollisionsEnabled(previewObject, false)
end

-------------------------------------------------
-- 🔥 DESTROY PREVIEW
-------------------------------------------------
function destroyPreviewObject()

    if isElement(previewObject) then
        destroyElement(previewObject)
    end

    previewObject = nil
end

-------------------------------------------------
-- 🔥 UPDATE PREVIEW
-------------------------------------------------
addEventHandler("onClientPreRender", root,
function()

    if not isElement(previewObject) then
        return
    end

    local px, py, pz =
        getElementPosition(localPlayer)

    local rz =
        getPedRotation(localPlayer)

    local distance = 2.5

    local x =
        distance * math.cos((rz+90)*math.pi/180)

    local y =
        distance * math.sin((rz+90)*math.pi/180)

    local nx = px + x
    local ny = py + y
    local nz = pz - 0.5

    setElementPosition(
        previewObject,
        nx,
        ny,
        nz
    )

    setElementRotation(
        previewObject,
        0,
        0,
        rz + previewRot
    )
end)

-------------------------------------------------
-- 🔥 RENDER
-------------------------------------------------
addEventHandler("onClientRender", root,
function()

    if not panelVisible then
        return
    end

    local mouse = getKeyState("mouse1")

    -------------------------------------------------
    -- 🔥 DRAG
    -------------------------------------------------
    local headerH = 42*sy

    if isCursorOver(panelX,panelY,420*sx,headerH) then

        if mouse and not drag and not click then

            local mx,my = getCursorPosition()

            mx = mx * screenW
            my = my * screenH

            drag = true

            dragX = mx - panelX
            dragY = my - panelY
        end
    end

    if not mouse then
        drag = false
    end

    if drag then

        local mx,my = getCursorPosition()

        mx = mx * screenW
        my = my * screenH

        panelX = mx - dragX
        panelY = my - dragY
    end

    -------------------------------------------------
    -- 🔥 PANEL
    -------------------------------------------------
    local panelW, panelH = 420*sx, 500*sy

    dxDrawRoundedRectangle(
        panelX - 2,
        panelY - 2,
        panelW + 4,
        panelH + 4,
        tocolor(180,35,35,90),
        14
    )

    dxDrawRoundedRectangle(
        panelX,
        panelY,
        panelW,
        panelH,
        tocolor(18,18,18,245),
        12
    )

    -------------------------------------------------
    -- 🔥 HEADER
    -------------------------------------------------
    dxDrawRoundedRectangle(
        panelX,
        panelY,
        panelW,
        42*sy,
        tocolor(155,30,30,255),
        12
    )

    dxDrawText(
        "Sistema de Bloqueos",
        panelX,
        panelY,
        panelX+panelW,
        panelY+42*sy,
        tocolor(255,255,255,255),
        1,
        robotoBold,
        "center",
        "center"
    )

    -------------------------------------------------
    -- 🔥 X
    -------------------------------------------------
    local closeX = panelX + panelW - 35*sx
    local closeY = panelY + 10*sy

    local hoverClose = isCursorOver(
        closeX,
        closeY,
        20*sx,
        20*sy
    )

    dxDrawText(
        "X",
        closeX,
        closeY,
        closeX + 20*sx,
        closeY + 20*sy,
        hoverClose and
        tocolor(255,80,80,255)
        or
        tocolor(255,255,255,255),
        1,
        robotoBold,
        "center",
        "center"
    )

    -------------------------------------------------
    -- 🔥 TABS
    -------------------------------------------------
    for i,v in ipairs(tabs) do

        local tx =
            panelX + ((i-1) * (panelW/2))

        local hover =
            isCursorOver(
                tx,
                panelY + 48*sy,
                panelW/2,
                32*sy
            )

        dxDrawRoundedRectangle(
            tx + 3*sx,
            panelY + 48*sy,
            panelW/2 - 6*sx,
            30*sy,
            currentTab == i and
            tocolor(185,40,40,255)
            or
            hover and
            tocolor(60,60,60,255)
            or
            tocolor(30,30,30,255),
            8
        )

        dxDrawText(
            v,
            tx,
            panelY + 48*sy,
            tx + panelW/2,
            panelY + 78*sy,
            tocolor(255,255,255,255),
            1,
            roboto,
            "center",
            "center"
        )

        if hover and mouse and not click then
            currentTab = i
        end
    end

    -------------------------------------------------
    -- 🔥 CREAR
    -------------------------------------------------
    if currentTab == 1 then

        local startY = panelY + 95*sy
        local itemH = 28*sy

        for i,v in ipairs(roadblockTypes) do

            local iy =
                startY + ((i-1)*(itemH+4*sy))

            local hover =
                isCursorOver(
                    panelX+12*sx,
                    iy,
                    panelW-24*sx,
                    itemH
                )

            dxDrawRoundedRectangle(
                panelX+12*sx,
                iy,
                panelW-24*sx,
                itemH,
                selectedRoadblock == i and
                tocolor(185,40,40,240)
                or
                hover and
                tocolor(60,60,60,240)
                or
                tocolor(28,28,28,240),
                8
            )

            dxDrawText(
                v,
                panelX+22*sx,
                iy,
                panelX+panelW,
                iy+itemH,
                tocolor(255,255,255,255),
                1,
                roboto,
                "left",
                "center"
            )

            dxDrawText(
                "#" .. roadblockID[i],
                panelX,
                iy,
                panelX + panelW - 18*sx,
                iy + itemH,
                tocolor(220,220,220,255),
                1,
                roboto,
                "right",
                "center"
            )

            -------------------------------------------------
            -- 🔥 SELECCIONAR + PREVIEW
            -------------------------------------------------
            if hover and mouse and not click then

                selectedRoadblock = i

                local model =
                    tonumber(roadblockID[i])

                local rot =
                    tonumber(roadblockRot[i])

                createPreviewObject(
                    model,
                    rot
                )
            end
        end

        -------------------------------------------------
        -- 🔥 BOTÓN
        -------------------------------------------------
        local btnW, btnH = 180*sx, 36*sy

        local btnX =
            panelX + (panelW/2 - btnW/2)

        local btnY =
            panelY + panelH - 50*sy

        local hoverBtn =
            isCursorOver(
                btnX,
                btnY,
                btnW,
                btnH
            )

        dxDrawRoundedRectangle(
            btnX,
            btnY,
            btnW,
            btnH,
            hoverBtn and
            tocolor(210,45,45,255)
            or
            tocolor(165,30,30,255),
            10
        )

        dxDrawText(
            "USAR BLOQUEO",
            btnX,
            btnY,
            btnX+btnW,
            btnY+btnH,
            tocolor(255,255,255,255),
            1,
            robotoBold,
            "center",
            "center"
        )

        if hoverBtn and mouse and not click then

            local objectid =
                tonumber(
                    roadblockID[selectedRoadblock]
                )

            local objectrot =
                tonumber(
                    roadblockRot[selectedRoadblock]
                )

            spawnTempObject(
                objectid,
                objectrot
            )

            destroyPreviewObject()

            panelVisible = false
            showCursor(false)
        end

    else

        -------------------------------------------------
        -- 🔥 MIS BLOQUEOS
        -------------------------------------------------
        local startY = panelY + 95*sy
        local itemH = 30*sy

        for i,v in ipairs(myRoadblocks) do

            local iy =
                startY + ((i-1)*(itemH+5*sy))

            dxDrawRoundedRectangle(
                panelX+12*sx,
                iy,
                panelW-24*sx,
                itemH,
                tocolor(30,30,30,240),
                8
            )

            dxDrawText(
                "Bloqueo #" .. v.id,
                panelX+22*sx,
                iy,
                panelX+panelW,
                iy+itemH,
                tocolor(255,255,255,255),
                1,
                roboto,
                "left",
                "center"
            )

            local delX =
                panelX + panelW - 60*sx

            local hoverDelete =
                isCursorOver(
                    delX,
                    iy + 4*sy,
                    35*sx,
                    22*sy
                )

            dxDrawRoundedRectangle(
                delX,
                iy + 4*sy,
                35*sx,
                22*sy,
                hoverDelete and
                tocolor(220,50,50,255)
                or
                tocolor(170,35,35,255),
                6
            )

            dxDrawText(
                "X",
                delX,
                iy + 4*sy,
                delX + 35*sx,
                iy + 26*sy,
                tocolor(255,255,255,255),
                1,
                robotoBold,
                "center",
                "center"
            )

            if hoverDelete and mouse and not click then

                triggerServerEvent(
                    "roadblock:delete",
                    localPlayer,
                    v.id
                )
            end
        end
    end

    -------------------------------------------------
    -- 🔥 CERRAR
    -------------------------------------------------
    if hoverClose and mouse and not click then

        panelVisible = false

        destroyPreviewObject()

        showCursor(false)
    end

    click = mouse

end)
-------------------------------------------------
-- 🔥 SPAWN TEMP
-------------------------------------------------
function spawnTempObject(objectid, objectrot)

    cleanupRoadblock()

    tempObjectID = objectid
    tempObjectRot = objectrot

    tempObject = createObject(
        objectid,
        0,
        0,
        0
    )

    setElementAlpha(tempObject, 180)

    bindKey(
        "lalt",
        "down",
        convertTempToRealObject
    )

    addEventHandler(
        "onClientPreRender",
        root,
        updateRoadblockObject
    )
end

-------------------------------------------------
-- 🔥 UPDATE OBJECT
-------------------------------------------------
function updateRoadblockObject()

    if not isElement(tempObject) then
        return
    end

    local px, py, pz =
        getElementPosition(localPlayer)

    local rz =
        getPedRotation(localPlayer)

    local distance = 3

    local x =
        distance * math.cos((rz+90)*math.pi/180)

    local y =
        distance * math.sin((rz+90)*math.pi/180)

    local nx = px + x
    local ny = py + y
    local nz = pz - 0.5

    local objrot = rz + tempObjectRot

    setElementPosition(
        tempObject,
        nx,
        ny,
        nz
    )

    setElementRotation(
        tempObject,
        0,
        0,
        objrot
    )

    tempObjectPosX = nx
    tempObjectPosY = ny
    tempObjectPosZ = nz
    tempObjectPosRot = objrot
end

-------------------------------------------------
-- 🔥 CREAR REAL
-------------------------------------------------
function convertTempToRealObject()

    if not isElement(tempObject) then
        return
    end

    triggerServerEvent(
        "roadblockCreateWorldObject",
        localPlayer,
        tempObjectID,
        tempObjectPosX,
        tempObjectPosY,
        tempObjectPosZ,
        tempObjectPosRot
    )

    cleanupRoadblock()

    outputChatBox(
        "Bloqueo colocado.",
        0,
        255,
        0
    )
end

-------------------------------------------------
-- 🔥 CLEAN
-------------------------------------------------
function cleanupRoadblock()

    if isElement(tempObject) then
        destroyElement(tempObject)
    end

    removeEventHandler(
        "onClientPreRender",
        root,
        updateRoadblockObject
    )

    unbindKey(
        "lalt",
        "down",
        convertTempToRealObject
    )

    tempObject = nil
end