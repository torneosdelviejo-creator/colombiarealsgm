using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;

public static class BakeWrapV4
{
    const int N = 256;
    const int MINL = 62;

    static float Clamp01(float t) { return t < 0 ? 0 : (t > 1 ? 1 : t); }
    static int ClampByte(int v) { return v < 0 ? 0 : (v > 255 ? 255 : v); }

    static Color C(int r, int g, int b) { return Color.FromArgb(255, ClampByte(r), ClampByte(g), ClampByte(b)); }

    static Color Lerp(Color a, Color b, float t)
    {
        t = Clamp01(t);
        return C(
            (int)(a.R + (b.R - a.R) * t),
            (int)(a.G + (b.G - a.G) * t),
            (int)(a.B + (b.B - a.B) * t));
    }

    static int Lum(Color c) { return (c.R * 3 + c.G * 6 + c.B) / 10; }

    static Color MinLum(Color c, int min)
    {
        int l = Lum(c);
        if (l >= min) return C(c.R, c.G, c.B);
        if (l < 1) return C(min, min, min);
        float s = min / (float)l;
        return C((int)(c.R * s), (int)(c.G * s), (int)(c.B * s));
    }

    static Color Shade(Color c, float k)
    {
        return MinLum(C((int)(c.R * k), (int)(c.G * k), (int)(c.B * k)), MINL);
    }

    static float Hash(int x, int y, int seed)
    {
        int n = x * 374761393 + y * 668265263 + seed * 1274126177;
        n = (n ^ (n >> 13)) * 1274126177;
        return ((n ^ (n >> 16)) & 0x7fffffff) / 2147483647f;
    }

    static bool IsUnused(Color p)
    {
        return p.R < 14 && p.G < 14 && p.B < 14;
    }

    static Color Sample(Bitmap bmp, float u, float v)
    {
        int w = bmp.Width, h = bmp.Height;
        u = ((u % w) + w) % w;
        v = ((v % h) + h) % h;
        int x0 = (int)u, y0 = (int)v;
        int x1 = (x0 + 1) % w, y1 = (y0 + 1) % h;
        float fx = u - x0, fy = v - y0;
        Color a = bmp.GetPixel(x0, y0);
        Color b = bmp.GetPixel(x1, y0);
        Color c = bmp.GetPixel(x0, y1);
        Color d = bmp.GetPixel(x1, y1);
        return Lerp(Lerp(a, b, fx), Lerp(c, d, fx), fy);
    }

    static Color Gauze(int x, int y, Color a, Color b, int seed)
    {
        float around = (float)Math.Sin(y * 0.085 + seed * 0.3) * 5.5f
                     + (float)Math.Sin(x * 0.04 + 1.1) * 2.2f;
        float wrap = x * 0.92f + y * 1.58f + around;
        float period = 12.5f;
        float band = wrap / period;
        int bi = (int)Math.Floor(band);
        float local = wrap - bi * period;
        Color baseC = ((bi + seed) & 1) == 0 ? a : b;
        float edge = 0f;
        if (local < 2.4f) edge = (2.4f - local) / 2.4f;
        if (local > period - 2.6f) edge = Math.Max(edge, (local - (period - 2.6f)) / 2.6f);
        float weave = ((x + y * 2) % 3 == 0 ? 0.07f : 0f) + ((y + seed) % 4 == 0 ? 0.04f : 0f);
        float fiber = Hash(x, y, seed) * 0.08f - 0.03f;
        float k = 1f - edge * 0.26f - weave - fiber;
        if (k < 0.72f) k = 0.72f;
        Color c = Shade(baseC, k);
        float stitch = (float)Math.Sin((x * 1.7f - y * 0.4f) * 0.55 + seed);
        if (stitch > 0.82f) c = Lerp(c, a, 0.18f);
        return MinLum(c, MINL);
    }

    static void StampSkull(Bitmap bmp, bool[,] used, int cx, int cy, int rad, Color fill, Color bone)
    {
        for (int y = cy - rad; y <= cy + rad; y++)
        {
            for (int x = cx - rad; x <= cx + rad; x++)
            {
                if (x < 0 || y < 0 || x >= N || y >= N || !used[x, y]) continue;
                int dx = x - cx, dy = y - cy;
                float r = (float)Math.Sqrt(dx * dx + dy * dy * 1.12);
                if (r > rad) continue;
                Color cur = bmp.GetPixel(x, y);
                if (r < rad * 0.92f)
                {
                    Color c = fill;
                    int ey = cy - rad / 4, ex1 = cx - rad / 3, ex2 = cx + rad / 3;
                    float e1 = (float)Math.Sqrt((x - ex1) * (x - ex1) + (y - ey) * (y - ey));
                    float e2 = (float)Math.Sqrt((x - ex2) * (x - ex2) + (y - ey) * (y - ey));
                    if (e1 < rad * 0.18f || e2 < rad * 0.18f) c = bone;
                    if (y > cy + rad / 6 && y < cy + rad / 2 && Math.Abs(dx) < rad * 0.28f && (y + x) % 3 != 0)
                        c = bone;
                    bmp.SetPixel(x, y, MinLum(Lerp(cur, c, 0.82f), MINL));
                }
            }
        }
    }

    static void StampFrog(Bitmap bmp, bool[,] used, int cx, int cy, int rad, Color body, Color eye)
    {
        for (int y = cy - rad; y <= cy + rad; y++)
        {
            for (int x = cx - rad - rad / 3; x <= cx + rad + rad / 3; x++)
            {
                if (x < 0 || y < 0 || x >= N || y >= N || !used[x, y]) continue;
                int dx = x - cx, dy = y - cy;
                float r = (float)Math.Sqrt(dx * dx * 0.7 + dy * dy);
                Color cur = bmp.GetPixel(x, y);
                if (r < rad * 0.95f)
                {
                    Color c = body;
                    int ey = cy - rad / 3;
                    float e1 = (float)Math.Sqrt((x - (cx - rad / 3)) * (x - (cx - rad / 3)) + (y - ey) * (y - ey));
                    float e2 = (float)Math.Sqrt((x - (cx + rad / 3)) * (x - (cx + rad / 3)) + (y - ey) * (y - ey));
                    if (e1 < rad * 0.22f || e2 < rad * 0.22f) c = eye;
                    bmp.SetPixel(x, y, MinLum(Lerp(cur, c, 0.78f), MINL));
                }
            }
        }
    }

    static Bitmap MakeGauze(bool[,] used, Color a, Color b, int seed, string kind)
    {
        Bitmap bmp = new Bitmap(N, N, PixelFormat.Format24bppRgb);
        using (Graphics g = Graphics.FromImage(bmp)) g.Clear(Color.Black);
        for (int y = 0; y < N; y++)
            for (int x = 0; x < N; x++)
                if (used[x, y])
                    bmp.SetPixel(x, y, Gauze(x, y, a, b, seed));

        if (kind == "selva")
        {
            Color skull = C(232, 214, 168);
            Color mouth = C(198, 92, 36);
            StampSkull(bmp, used, 48, 40, 18, skull, mouth);
            StampSkull(bmp, used, 170, 58, 16, skull, mouth);
            StampSkull(bmp, used, 92, 150, 17, skull, mouth);
            StampSkull(bmp, used, 210, 188, 15, skull, mouth);
        }
        else if (kind == "ranas")
        {
            Color body = C(92, 168, 52);
            Color eye = C(240, 236, 120);
            StampFrog(bmp, used, 56, 48, 16, body, eye);
            StampFrog(bmp, used, 168, 70, 14, body, eye);
            StampFrog(bmp, used, 100, 168, 17, body, eye);
            StampFrog(bmp, used, 200, 196, 13, body, eye);
        }
        else if (kind == "vendaje")
        {
            Color skull = C(210, 196, 168);
            Color mouth = C(140, 92, 64);
            StampSkull(bmp, used, 60, 46, 15, skull, mouth);
            StampSkull(bmp, used, 188, 162, 14, skull, mouth);
        }
        return bmp;
    }

    static Bitmap MakeLuxury(bool[,] used, Bitmap tile, Color fallback, int seed)
    {
        Bitmap bmp = new Bitmap(N, N, PixelFormat.Format24bppRgb);
        using (Graphics g = Graphics.FromImage(bmp)) g.Clear(Color.Black);
        float scale = tile.Width / (float)N;
        for (int y = 0; y < N; y++)
        {
            for (int x = 0; x < N; x++)
            {
                if (!used[x, y]) continue;
                float around = (float)Math.Sin(y * 0.09 + seed) * 8f;
                Color s = Sample(tile, (x + around) * scale * 0.92f, y * scale * 0.92f);
                if (Lum(s) < 18)
                    s = Lerp(s, fallback, 0.55f);
                float wrap = (float)Math.Sin((x * 0.9 + y * 1.5) * 0.12) * 0.08f;
                bmp.SetPixel(x, y, MinLum(Shade(s, 0.94f - wrap), 28));
            }
        }
        return bmp;
    }

    static Bitmap Variant(Bitmap src, bool[,] used, float k)
    {
        Bitmap bmp = new Bitmap(N, N, PixelFormat.Format24bppRgb);
        for (int y = 0; y < N; y++)
            for (int x = 0; x < N; x++)
            {
                if (!used[x, y]) { bmp.SetPixel(x, y, Color.Black); continue; }
                Color c = src.GetPixel(x, y);
                bmp.SetPixel(x, y, MinLum(Shade(c, k), 28));
            }
        return bmp;
    }

    static void Save256(Bitmap bmp, string path)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        using (Bitmap copy = new Bitmap(N, N, PixelFormat.Format24bppRgb))
        {
            using (Graphics g = Graphics.FromImage(copy))
            {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.DrawImage(bmp, 0, 0, N, N);
            }
            copy.Save(path, ImageFormat.Png);
        }
    }

    static void SaveSkin(string[] roots, string key, Bitmap wood, Bitmap upper, Bitmap pbs)
    {
        foreach (string root in roots)
        {
            string dir = Path.Combine(root, "textures", key);
            Save256(wood, Path.Combine(dir, "wood.png"));
            Save256(upper, Path.Combine(dir, "upper.png"));
            Save256(pbs, Path.Combine(dir, "PBS.png"));
        }
    }

    static void SavePreview(string[] roots, string name, string srcPath)
    {
        if (!File.Exists(srcPath)) return;
        using (Bitmap src = new Bitmap(srcPath))
        using (Bitmap dst = new Bitmap(640, 320, PixelFormat.Format24bppRgb))
        using (Graphics g = Graphics.FromImage(dst))
        {
            g.Clear(Color.FromArgb(8, 18, 32));
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.SmoothingMode = SmoothingMode.HighQuality;
            float scale = Math.Max(640f / src.Width, 320f / src.Height);
            int w = (int)(src.Width * scale), h = (int)(src.Height * scale);
            g.DrawImage(src, (640 - w) / 2, (320 - h) / 2, w, h);
            foreach (string root in roots)
            {
                string dir = Path.Combine(root, "previews");
                Directory.CreateDirectory(dir);
                dst.Save(Path.Combine(dir, name), ImageFormat.Png);
            }
        }
    }

    public static string Run(string camoPath, string srcRoot, string liveRoot, string assets)
    {
        string[] roots = new[] { srcRoot, liveRoot };
        using (Bitmap camo = new Bitmap(camoPath))
        using (Bitmap mask = new Bitmap(camo, N, N))
        {
            bool[,] used = new bool[N, N];
            int nUsed = 0;
            for (int y = 0; y < N; y++)
                for (int x = 0; x < N; x++)
                {
                    used[x, y] = !IsUnused(mask.GetPixel(x, y));
                    if (used[x, y]) nUsed++;
                }

            Color beige = C(196, 176, 132);
            Color dirt = C(148, 126, 88);
            Color lime = C(154, 196, 52);
            Color orange = C(222, 148, 36);
            Color olive = C(86, 140, 48);
            Color pink = C(236, 120, 168);
            Color pinkD = C(196, 72, 128);
            Color teal = C(48, 196, 196);
            Color tan = C(210, 176, 118);
            Color white = C(232, 232, 228);
            Color grey = C(118, 118, 122);
            Color charcoal = C(48, 48, 52);
            Color gold = C(236, 176, 48);
            Color mag = C(196, 64, 180);

            string[] wraps = { "vendaje", "selva", "ranas", "vaca", "pesadillas", "bn" };
            Color[] a = { beige, lime, lime, pink, teal, white };
            Color[] b = { dirt, orange, olive, pinkD, tan, grey };
            int[] seeds = { 3, 7, 11, 13, 17, 19 };

            for (int i = 0; i < wraps.Length; i++)
            {
                using (Bitmap wood = MakeGauze(used, a[i], b[i], seeds[i], wraps[i]))
                using (Bitmap upper = Variant(wood, used, 1.06f))
                using (Bitmap pbs = Variant(wood, used, 0.90f))
                    SaveSkin(roots, wraps[i], wood, upper, pbs);
            }

            string[] lux = { "moschino", "moschino2", "dragonball", "boss" };
            string[] tiles = {
                Path.Combine(assets, "lux_moschino_tile.png"),
                Path.Combine(assets, "lux_moschino2_tile.png"),
                Path.Combine(assets, "lux_dragonball_tile.png"),
                Path.Combine(assets, "lux_boss_tile.png")
            };
            Color[] fb = { charcoal, mag, gold, white };

            for (int i = 0; i < lux.Length; i++)
            {
                if (!File.Exists(tiles[i])) continue;
                using (Bitmap tile = new Bitmap(tiles[i]))
                using (Bitmap wood = MakeLuxury(used, tile, fb[i], 21 + i))
                using (Bitmap upper = Variant(wood, used, 1.08f))
                using (Bitmap pbs = Variant(wood, used, 0.88f))
                    SaveSkin(roots, lux[i], wood, upper, pbs);
            }

            SavePreview(roots, "vendaje.png", Path.Combine(assets, "prev_vendaje_ak.png"));
            SavePreview(roots, "selva.png", Path.Combine(assets, "prev_selva_ak.png"));
            SavePreview(roots, "ranas.png", Path.Combine(assets, "prev_ranas_ak.png"));
            SavePreview(roots, "vaca.png", Path.Combine(assets, "prev_vaca_ak.png"));
            SavePreview(roots, "pesadillas.png", Path.Combine(assets, "prev_pesadillas_ak.png"));
            SavePreview(roots, "bn.png", Path.Combine(assets, "prev_bn_ak.png"));
            SavePreview(roots, "moschino.png", Path.Combine(assets, "prev_moschino_ak.png"));
            SavePreview(roots, "moschino2.png", Path.Combine(assets, "prev_moschino2_ak.png"));
            SavePreview(roots, "dragonball.png", Path.Combine(assets, "prev_dragonball_ak.png"));
            SavePreview(roots, "boss.png", Path.Combine(assets, "prev_boss_ak.png"));

            SavePreview(roots, "m4_vendaje.png", Path.Combine(assets, "prev_vendaje_m4.png"));
            SavePreview(roots, "m4_selva.png", Path.Combine(assets, "prev_selva_m4.png"));
            SavePreview(roots, "m4_ranas.png", Path.Combine(assets, "prev_ranas_m4.png"));
            SavePreview(roots, "m4_vaca.png", Path.Combine(assets, "prev_vaca_m4.png"));
            SavePreview(roots, "m4_pesadillas.png", Path.Combine(assets, "prev_pesadillas_m4.png"));
            SavePreview(roots, "m4_bn.png", Path.Combine(assets, "prev_bn_m4.png"));
            SavePreview(roots, "m4_moschino.png", Path.Combine(assets, "prev_moschino_m4.png"));
            SavePreview(roots, "m4_moschino2.png", Path.Combine(assets, "prev_moschino2_m4.png"));
            SavePreview(roots, "m4_dragonball.png", Path.Combine(assets, "prev_dragonball_m4.png"));
            SavePreview(roots, "m4_boss.png", Path.Combine(assets, "prev_boss_m4.png"));

            return "ok used=" + nUsed;
        }
    }
}
