using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class OjosBakeV1
{
    const int N = 256;

    static bool Unused(Color p) { return p.R < 14 && p.G < 14 && p.B < 14; }
    static int Lum(Color c) { return (c.R * 3 + c.G * 6 + c.B) / 10; }

    static Bitmap Knockout(Bitmap src)
    {
        int w = src.Width, h = src.Height;
        Bitmap dst = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(dst)) g.DrawImage(src, 0, 0, w, h);
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                Color c = dst.GetPixel(x, y);
                bool mag = c.R > 180 && c.B > 180 && c.G < 120;
                bool white = c.R > 248 && c.G > 248 && c.B > 248;
                if (mag || white)
                    dst.SetPixel(x, y, Color.FromArgb(0, c));
            }
        return dst;
    }

    public static string Run(string camoPath, string srcRoot, string liveRoot, string assets)
    {
        string[] dests = new[] { srcRoot, liveRoot };
        using (Bitmap camo = new Bitmap(camoPath))
        using (Bitmap mask = new Bitmap(camo, N, N))
        using (Bitmap graf = new Bitmap(Path.Combine(assets, "ojos_graffiti_uv.png")))
        using (Bitmap grafN = new Bitmap(graf, N, N))
        using (Bitmap woodSrc = new Bitmap(Path.Combine(srcRoot, "textures", "vendaje", "wood.png")))
        using (Bitmap woodN = new Bitmap(woodSrc, N, N))
        using (Bitmap upper = new Bitmap(N, N, PixelFormat.Format24bppRgb))
        {
            for (int y = 0; y < N; y++)
                for (int x = 0; x < N; x++)
                {
                    if (Unused(mask.GetPixel(x, y)))
                    {
                        upper.SetPixel(x, y, Color.Black);
                        continue;
                    }
                    Color s = grafN.GetPixel(x, y);
                    if (Lum(s) < 18) s = Color.FromArgb(255, 168, 42, 150);
                    upper.SetPixel(x, y, s);
                }
            foreach (string root in dests)
            {
                string dir = Path.Combine(root, "textures", "ojos");
                Directory.CreateDirectory(dir);
                woodN.Save(Path.Combine(dir, "wood.png"), ImageFormat.Png);
                upper.Save(Path.Combine(dir, "upper.png"), ImageFormat.Png);
                upper.Save(Path.Combine(dir, "PBS.png"), ImageFormat.Png);
            }
        }

        string srcPrev = Path.Combine(assets, "prev_ojos_exact_ak.png");
        using (Bitmap raw = new Bitmap(srcPrev))
        using (Bitmap ko = Knockout(raw))
        using (Bitmap dst = new Bitmap(640, 320, PixelFormat.Format32bppArgb))
        using (Graphics g = Graphics.FromImage(dst))
        {
            g.Clear(Color.Transparent);
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            float scale = Math.Min(600f / ko.Width, 300f / ko.Height);
            int w = (int)(ko.Width * scale), h = (int)(ko.Height * scale);
            g.DrawImage(ko, (640 - w) / 2, (320 - h) / 2, w, h);
            foreach (string root in dests)
            {
                string dir = Path.Combine(root, "previews");
                Directory.CreateDirectory(dir);
                dst.Save(Path.Combine(dir, "ojos.png"), ImageFormat.Png);
                dst.Save(Path.Combine(dir, "m4_ojos.png"), ImageFormat.Png);
            }
        }
        return "ok";
    }
}
