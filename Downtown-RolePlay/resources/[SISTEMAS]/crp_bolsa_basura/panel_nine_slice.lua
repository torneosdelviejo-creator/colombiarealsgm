function dxDrawNineSlice(texture, x, y, w, h, slice, color, postGUI)
    if not isElement(texture) then
        return false
    end
    color = color or tocolor(255, 255, 255, 255)
    postGUI = postGUI == true

    local tw, th = dxGetMaterialSize(texture)
    tw = (tw and tw > 0) and tw or 547
    th = (th and th > 0) and th or 547
    slice = slice or 27
    slice = math.min(slice, math.floor(math.min(tw, th) / 2) - 1)
    if slice < 2 or w < slice * 2 or h < slice * 2 then
        dxDrawImage(x, y, w, h, texture, 0, 0, 0, color, postGUI)
        return true
    end

    local sw, sh = slice, slice
    local mw, mh = w - sw * 2, h - sh * 2
    local tsw, tsh = tw - sw * 2, th - sh * 2

    dxDrawImageSection(x, y, sw, sh, 0, 0, sw, sh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw, y, mw, sh, sw, 0, tsw, sh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw + mw, y, sw, sh, tw - sw, 0, sw, sh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x, y + sh, sw, mh, 0, sh, sw, tsh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw, y + sh, mw, mh, sw, sh, tsw, tsh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw + mw, y + sh, sw, mh, tw - sw, sh, sw, tsh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x, y + sh + mh, sw, sh, 0, th - sh, sw, sh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw, y + sh + mh, mw, sh, sw, th - sh, tsw, sh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw + mw, y + sh + mh, sw, sh, tw - sw, th - sh, sw, sh, texture, 0, 0, 0, color, postGUI)
    return true
end
