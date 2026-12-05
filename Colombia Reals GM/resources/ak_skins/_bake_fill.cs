using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

public static class BakeFillHolesV2
{
    const int MINL_COLOR = 38;
    const int MINL_BLACK = 28;

    static int ClampByte(int v) { return v < 0 ? 0 : (v > 255 ? 255 : v); }
    static int Lum(Color c) { return (c.R * 3 + c.G * 6 + c.B) / 10; }
    static bool IsHole(Color p) { return p.R < 14 && p.G < 14 && p.B < 14; }

    static Color Lift(Color c, int minL)
    {
        int l = Lum(c);
        if (l >= minL) return Color.FromArgb(255, c.R, c.G, c.B);
        if (l < 1) return Color.FromArgb(255, minL, minL, minL);
        float s = minL / (float)l;
        return Color.FromArgb(255,
            ClampByte((int)(c.R * s)),
            ClampByte((int)(c.G * s)),
            ClampByte((int)(c.B * s)));
    }

    static void Fill(Bitmap bmp, bool keepDark)
    {
        int w = bmp.Width, h = bmp.Height;
        int minL = keepDark ? MINL_BLACK : MINL_COLOR;
        Color[] px = new Color[w * h];
        bool[] solid = new bool[w * h];
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                Color c = bmp.GetPixel(x, y);
                int i = y * w + x;
                px[i] = c;
                solid[i] = !IsHole(c);
            }

        int[] dx = { -1, 1, 0, 0, -1, 1, -1, 1 };
        int[] dy = { 0, 0, -1, 1, -1, -1, 1, 1 };
        bool changed = true;
        int guard = 0;
        while (changed && guard++ < 96)
        {
            changed = false;
            Color[] next = (Color[])px.Clone();
            bool[] nextSolid = (bool[])solid.Clone();
            for (int y = 0; y < h; y++)
            {
                for (int x = 0; x < w; x++)
                {
                    int i = y * w + x;
                    if (solid[i]) continue;
                    int sr = 0, sg = 0, sb = 0, n = 0;
                    for (int k = 0; k < 8; k++)
                    {
                        int nx = x + dx[k], ny = y + dy[k];
                        if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
                        int j = ny * w + nx;
                        if (!solid[j]) continue;
                        sr += px[j].R; sg += px[j].G; sb += px[j].B;
                        n++;
                    }
                    if (n == 0) continue;
                    next[i] = Color.FromArgb(255, sr / n, sg / n, sb / n);
                    nextSolid[i] = true;
                    changed = true;
                }
            }
            px = next;
            solid = nextSolid;
        }

        int fr = 0, fg = 0, fb = 0, fn = 0;
        for (int i = 0; i < px.Length; i++)
            if (solid[i]) { fr += px[i].R; fg += px[i].G; fb += px[i].B; fn++; }
        Color fill = fn > 0
            ? Color.FromArgb(255, fr / fn, fg / fn, fb / fn)
            : Color.FromArgb(255, minL + 8, minL + 8, minL + 8);

        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                int i = y * w + x;
                Color c = solid[i] ? px[i] : fill;
                bmp.SetPixel(x, y, Lift(c, minL));
            }
    }

    public static string Run(string texRoot)
    {
        int n = 0;
        foreach (string dir in Directory.GetDirectories(texRoot))
        {
            string name = Path.GetFileName(dir).ToLowerInvariant();
            bool keepDark = name == "negro" || name == "bn" || name == "boss" || name == "moschino";
            string[] files = { "wood.png", "upper.png", "PBS.png" };
            foreach (string f in files)
            {
                string path = Path.Combine(dir, f);
                if (!File.Exists(path)) continue;
                byte[] bytes = File.ReadAllBytes(path);
                using (MemoryStream ms = new MemoryStream(bytes))
                using (Bitmap src = new Bitmap(ms))
                using (Bitmap dst = new Bitmap(src.Width, src.Height, PixelFormat.Format24bppRgb))
                {
                    using (Graphics g = Graphics.FromImage(dst))
                        g.DrawImage(src, 0, 0, src.Width, src.Height);
                    Fill(dst, keepDark);
                    dst.Save(path, ImageFormat.Png);
                    n++;
                }
            }
        }
        return "filled=" + n;
    }
}
