using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;

public static class BakeFixV1
{
    const int N = 256;
    const int MINL = 48;

    static int ClampByte(int v) { return v < 0 ? 0 : (v > 255 ? 255 : v); }
    static Color C(int r, int g, int b) { return Color.FromArgb(255, ClampByte(r), ClampByte(g), ClampByte(b)); }
    static int Lum(Color c) { return (c.R * 3 + c.G * 6 + c.B) / 10; }
    static bool IsUnused(Color p) { return p.R < 14 && p.G < 14 && p.B < 14; }
    static float Clamp01(float t) { return t < 0 ? 0 : (t > 1 ? 1 : t); }

    static Color Lerp(Color a, Color b, float t)
    {
        t = Clamp01(t);
        return C((int)(a.R + (b.R - a.R) * t), (int)(a.G + (b.G - a.G) * t), (int)(a.B + (b.B - a.B) * t));
    }

    static Color Sample(Bitmap bmp, float u, float v)
    {
        int w = bmp.Width, h = bmp.Height;
        u = ((u % w) + w) % w;
        v = ((v % h) + h) % h;
        int x0 = (int)u, y0 = (int)v;
        return bmp.GetPixel(x0, y0);
    }

    static Color DistKey(Color a, Color b)
    {
        return C(Math.Abs(a.R - b.R), Math.Abs(a.G - b.G), Math.Abs(a.B - b.B));
    }

    static int ColorDist(Color a, Color b)
    {
        int dr = a.R - b.R, dg = a.G - b.G, db = a.B - b.B;
        return dr * dr + dg * dg + db * db;
    }

    static Bitmap Knockout(Bitmap src)
    {
        int w = src.Width, h = src.Height;
        Bitmap dst = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(dst))
            g.DrawImage(src, 0, 0, w, h);

        bool[,] kill = new bool[w, h];
        Queue<Point> q = new Queue<Point>();
        Color[] seeds = new Color[8];
        int si = 0;
        int[][] corners = new int[][] {
            new[]{0,0}, new[]{w-1,0}, new[]{0,h-1}, new[]{w-1,h-1},
            new[]{w/2,0}, new[]{w/2,h-1}, new[]{0,h/2}, new[]{w-1,h/2}
        };
        foreach (var p in corners)
        {
            Color c = dst.GetPixel(p[0], p[1]);
            seeds[si++] = c;
            q.Enqueue(new Point(p[0], p[1]));
            kill[p[0], p[1]] = true;
        }

        int thresh = 46 * 46;
        // magenta always keys
        while (q.Count > 0)
        {
            Point p = q.Dequeue();
            Color cur = dst.GetPixel(p.X, p.Y);
            int[] dx = { -1, 1, 0, 0 };
            int[] dy = { 0, 0, -1, 1 };
            for (int i = 0; i < 4; i++)
            {
                int nx = p.X + dx[i], ny = p.Y + dy[i];
                if (nx < 0 || ny < 0 || nx >= w || ny >= h || kill[nx, ny]) continue;
                Color n = dst.GetPixel(nx, ny);
                bool mag = n.R > 200 && n.B > 200 && n.G < 90;
                bool nearSeed = false;
                for (int s = 0; s < seeds.Length; s++)
                    if (ColorDist(n, seeds[s]) < thresh) { nearSeed = true; break; }
                bool nearCur = ColorDist(n, cur) < thresh;
                bool white = n.R > 245 && n.G > 245 && n.B > 245;
                if (mag || ((nearSeed || nearCur) && (nearSeed || white || mag)))
                {
                    kill[nx, ny] = true;
                    q.Enqueue(new Point(nx, ny));
                }
            }
        }

        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                Color c = dst.GetPixel(x, y);
                bool mag = c.R > 180 && c.B > 180 && c.G < 110;
                if (kill[x, y] || mag)
                    dst.SetPixel(x, y, Color.FromArgb(0, c.R, c.G, c.B));
            }
        return dst;
    }

    static void SavePng(Bitmap bmp, string path)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        bmp.Save(path, ImageFormat.Png);
    }

    static void FitPreview(Bitmap src, string path)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        using (Bitmap dst = new Bitmap(640, 320, PixelFormat.Format32bppArgb))
        using (Graphics g = Graphics.FromImage(dst))
        {
            g.Clear(Color.Transparent);
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.SmoothingMode = SmoothingMode.HighQuality;
            float scale = Math.Min(600f / src.Width, 300f / src.Height);
            int w = Math.Max(1, (int)(src.Width * scale));
            int h = Math.Max(1, (int)(src.Height * scale));
            g.DrawImage(src, (640 - w) / 2, (320 - h) / 2, w, h);
            dst.Save(path, ImageFormat.Png);
        }
    }

    static void ProcessPreview(string srcPath, string[] dests, string name)
    {
        if (!File.Exists(srcPath)) return;
        using (Bitmap src = new Bitmap(srcPath))
        using (Bitmap ko = Knockout(src))
        {
            foreach (string root in dests)
                FitPreview(ko, Path.Combine(root, "previews", name));
        }
    }

    static Bitmap BakeTile(bool[,] used, Bitmap tile)
    {
        Bitmap bmp = new Bitmap(N, N, PixelFormat.Format24bppRgb);
        using (Graphics g = Graphics.FromImage(bmp)) g.Clear(Color.Black);
        float scale = tile.Width / (float)N;
        for (int y = 0; y < N; y++)
            for (int x = 0; x < N; x++)
            {
                if (!used[x, y]) continue;
                Color s = Sample(tile, x * scale, y * scale);
                if (Lum(s) < 22) s = C(160, 40, 140);
                bmp.SetPixel(x, y, s);
            }
        return bmp;
    }

    public static string Run(string camoPath, string srcRoot, string liveRoot, string assets)
    {
        string[] dests = new[] { srcRoot, liveRoot };

        using (Bitmap blue = new Bitmap(64, 64, PixelFormat.Format24bppRgb))
        using (Graphics g = Graphics.FromImage(blue))
        {
            g.Clear(Color.FromArgb(12, 52, 140));
            foreach (string root in dests)
            {
                string dir = Path.Combine(root, "assets");
                Directory.CreateDirectory(dir);
                blue.Save(Path.Combine(dir, "preview_back.png"), ImageFormat.Png);
            }
        }

        using (Bitmap camo = new Bitmap(camoPath))
        using (Bitmap mask = new Bitmap(camo, N, N))
        {
            bool[,] used = new bool[N, N];
            for (int y = 0; y < N; y++)
                for (int x = 0; x < N; x++)
                    used[x, y] = !IsUnused(mask.GetPixel(x, y));

            string vendajeWood = Path.Combine(srcRoot, "textures", "vendaje", "wood.png");
            string tilePath = Path.Combine(assets, "graffiti_ojos_tile.png");
            using (Bitmap woodSrc = new Bitmap(vendajeWood))
            using (Bitmap tile = new Bitmap(tilePath))
            using (Bitmap upper = BakeTile(used, tile))
            {
                foreach (string root in dests)
                {
                    string dir = Path.Combine(root, "textures", "ojos");
                    Directory.CreateDirectory(dir);
                    using (Bitmap wood = new Bitmap(woodSrc, N, N))
                        SavePng(wood, Path.Combine(dir, "wood.png"));
                    SavePng(upper, Path.Combine(dir, "upper.png"));
                    SavePng(upper, Path.Combine(dir, "PBS.png"));
                }
            }
        }

        var pairs = new[] {
            new[]{ "prev_vendaje_ak.png", "vendaje.png" },
            new[]{ "prev_selva_ak.png", "selva.png" },
            new[]{ "prev_ranas_ak.png", "ranas.png" },
            new[]{ "prev_vaca_ak.png", "vaca.png" },
            new[]{ "prev_pesadillas_ak.png", "pesadillas.png" },
            new[]{ "prev_bn_ak.png", "bn.png" },
            new[]{ "prev_moschino_ak.png", "moschino.png" },
            new[]{ "prev_moschino2_ak.png", "moschino2.png" },
            new[]{ "prev_dragonball_ak.png", "dragonball.png" },
            new[]{ "prev_boss_ak.png", "boss.png" },
            new[]{ "prev_ojos_ak.png", "ojos.png" },
            new[]{ "prev_vendaje_m4.png", "m4_vendaje.png" },
            new[]{ "prev_selva_m4.png", "m4_selva.png" },
            new[]{ "prev_ranas_m4.png", "m4_ranas.png" },
            new[]{ "prev_vaca_m4.png", "m4_vaca.png" },
            new[]{ "prev_pesadillas_m4.png", "m4_pesadillas.png" },
            new[]{ "prev_bn_m4.png", "m4_bn.png" },
            new[]{ "prev_moschino_m4.png", "m4_moschino.png" },
            new[]{ "prev_moschino2_m4.png", "m4_moschino2.png" },
            new[]{ "prev_dragonball_m4.png", "m4_dragonball.png" },
            new[]{ "prev_boss_m4.png", "m4_boss.png" },
            new[]{ "prev_ojos_m4.png", "m4_ojos.png" },
        };
        foreach (var p in pairs)
            ProcessPreview(Path.Combine(assets, p[0]), dests, p[1]);

        return "ok";
    }
}
