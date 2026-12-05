local sx, sy = guiGetScreenSize()
function dxDrawRoundedRectangle(x, y, rx, ry, color, radius, corner)
    if not corner then corner = 'all' end
    radius = (radius * sy) / 1360
    rx = rx - radius * 2
    ry = ry - radius * 2
    x = x + radius
    y = y + radius
 
    if (rx >= 0) and (ry >= 0) then
       dxDrawRectangle(x, y, rx, ry, color)
       dxDrawRectangle(x, y - radius, rx, radius, color)
       dxDrawRectangle(x, y + ry, rx, radius, color)
       dxDrawRectangle(x - radius, y, radius, ry, color)
       dxDrawRectangle(x + rx, y, radius, ry, color)
 
       if corner == 'all' or corner[1] then
          dxDrawCircle(x, y, radius, 180, 270, color, color, 7)
       else 
          dxDrawRectangle(x, y, - radius, - radius, color)
       end
 
       if corner == 'all' or corner[2] then
          dxDrawCircle(x + rx, y, radius, 270, 360, color, color, 7)
       else 
          dxDrawRectangle(x + rx, y-radius,  radius, radius, color)
       end
 
       if corner == 'all' or corner[3] then
          dxDrawCircle(x + rx, y + ry, radius, 0, 90, color, color, 7)
       else 
          dxDrawRectangle(x + rx, y + ry, radius, radius, color)
       end
 
       if corner == 'all' or corner[4] then
          dxDrawCircle(x, y + ry, radius, 90, 180, color, color, 7)
       else 
          dxDrawRectangle(x, y + (ry + radius), - radius, -radius, color)
       end
    end
 end
