using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Linq;
using System.Runtime.InteropServices;

public static class Pix {
    public static int[] Load(string path, out int w, out int h) {
        using (var b = new Bitmap(path)) {
            w = b.Width; h = b.Height;
            using (var c = new Bitmap(w, h, PixelFormat.Format32bppArgb)) {
                using (var g = Graphics.FromImage(c)) g.DrawImage(b, 0, 0, w, h);
                var d = c.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
                var px = new int[w * h];
                Marshal.Copy(d.Scan0, px, 0, px.Length);
                c.UnlockBits(d);
                return px;
            }
        }
    }

    public static void Save(int[] px, int w, int h, string path) {
        using (var b = new Bitmap(w, h, PixelFormat.Format32bppArgb)) {
            var d = b.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
            Marshal.Copy(px, 0, d.Scan0, px.Length);
            b.UnlockBits(d);
            b.Save(path, ImageFormat.Png);
        }
    }

    static int A(int c) { return (c >> 24) & 255; }
    static int R(int c) { return (c >> 16) & 255; }
    static int G(int c) { return (c >> 8) & 255; }
    static int B(int c) { return c & 255; }
    static int Argb(int a, int r, int g, int b) { return (a << 24) | (r << 16) | (g << 8) | b; }

    /// Box-averages factor x factor blocks; alpha becomes 0 or 255.
    public static int[] Down(int[] px, int w, int h, int f, out int ow, out int oh) {
        ow = w / f; oh = h / f;
        var o = new int[ow * oh];
        for (int y = 0; y < oh; y++) for (int x = 0; x < ow; x++) {
            long sa = 0, sr = 0, sg = 0, sb = 0;
            for (int j = 0; j < f; j++) for (int i = 0; i < f; i++) {
                int c = px[(y * f + j) * w + x * f + i]; int a = A(c);
                sa += a; sr += R(c) * a; sg += G(c) * a; sb += B(c) * a;
            }
            int n = f * f;
            if (sa * 2 < 255L * n) { o[y * ow + x] = 0; continue; }
            o[y * ow + x] = Argb(255, (int)(sr / sa), (int)(sg / sa), (int)(sb / sa));
        }
        return o;
    }

    /// Median cut then k-means refinement over opaque pixels.
    public static void Quantize(int[] px, int colors) {
        var pts = new List<int[]>();
        foreach (var c in px) if (A(c) == 255) pts.Add(new[] { R(c), G(c), B(c) });
        if (pts.Count == 0) return;
        var boxes = new List<List<int[]>> { pts };
        while (boxes.Count < colors) {
            int bi = -1, bestRange = -1, bestCh = 0;
            for (int k = 0; k < boxes.Count; k++) {
                if (boxes[k].Count < 2) continue;
                for (int ch = 0; ch < 3; ch++) {
                    int lo = 255, hi = 0;
                    foreach (var p in boxes[k]) { lo = Math.Min(lo, p[ch]); hi = Math.Max(hi, p[ch]); }
                    if (hi - lo > bestRange) { bestRange = hi - lo; bi = k; bestCh = ch; }
                }
            }
            if (bi < 0 || bestRange <= 0) break;
            var box = boxes[bi]; int chn = bestCh;
            box.Sort((a, b) => a[chn].CompareTo(b[chn]));
            int mid = box.Count / 2;
            boxes[bi] = box.GetRange(0, mid);
            boxes.Add(box.GetRange(mid, box.Count - mid));
        }
        var pal = boxes.Select(bx => new double[] { bx.Average(p => p[0]), bx.Average(p => p[1]), bx.Average(p => p[2]) }).ToArray();
        for (int it = 0; it < 4; it++) {
            var sum = new double[pal.Length, 3]; var cnt = new int[pal.Length];
            foreach (var p in pts) { int k = Nearest(pal, p[0], p[1], p[2]); sum[k, 0] += p[0]; sum[k, 1] += p[1]; sum[k, 2] += p[2]; cnt[k]++; }
            for (int k = 0; k < pal.Length; k++) if (cnt[k] > 0) pal[k] = new[] { sum[k, 0] / cnt[k], sum[k, 1] / cnt[k], sum[k, 2] / cnt[k] };
        }
        var cache = new Dictionary<int, int>();
        for (int i = 0; i < px.Length; i++) {
            int c = px[i]; if (A(c) != 255) { px[i] = 0; continue; }
            int key = c & 0xFFFFFF, v;
            if (!cache.TryGetValue(key, out v)) {
                var q = pal[Nearest(pal, R(c), G(c), B(c))];
                v = Argb(255, (int)Math.Round(q[0]), (int)Math.Round(q[1]), (int)Math.Round(q[2]));
                cache[key] = v;
            }
            px[i] = v;
        }
    }

    static int Nearest(double[][] pal, int r, int g, int b) {
        int best = 0; double bd = double.MaxValue;
        for (int k = 0; k < pal.Length; k++) {
            double dr = pal[k][0] - r, dg = pal[k][1] - g, db = pal[k][2] - b;
            double d = dr * dr * 0.3 + dg * dg * 0.59 + db * db * 0.11;
            if (d < bd) { bd = d; best = k; }
        }
        return best;
    }

    public static int[] Up(int[] px, int w, int h, int f) {
        var o = new int[w * f * h * f];
        for (int y = 0; y < h * f; y++) for (int x = 0; x < w * f; x++) o[y * w * f + x] = px[(y / f) * w + x / f];
        return o;
    }

    public static int[] Crop(int[] px, int w, int x0, int y0, int cw, int ch) {
        var o = new int[cw * ch];
        for (int y = 0; y < ch; y++) for (int x = 0; x < cw; x++) o[y * cw + x] = px[(y0 + y) * w + x0 + x];
        return o;
    }

    /// Bounding boxes of opaque islands (alpha > 16), merging islands closer than gap pixels.
    public static List<int[]> Islands(int[] px, int w, int h, int gap) {
        var seen = new bool[w * h];
        var boxes = new List<int[]>();
        var stack = new Stack<int>();
        for (int s = 0; s < px.Length; s++) {
            if (seen[s] || A(px[s]) <= 16) continue;
            int x0 = w, y0 = h, x1 = 0, y1 = 0;
            stack.Push(s); seen[s] = true;
            while (stack.Count > 0) {
                int p = stack.Pop(); int x = p % w, y = p / w;
                x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y);
                for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) {
                    int nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
                    int q = ny * w + nx; if (seen[q] || A(px[q]) <= 16) continue;
                    seen[q] = true; stack.Push(q);
                }
            }
            boxes.Add(new[] { x0, y0, x1, y1 });
        }
        bool merged = true;
        while (merged) {
            merged = false;
            for (int i = 0; i < boxes.Count && !merged; i++) for (int j = i + 1; j < boxes.Count && !merged; j++) {
                var a = boxes[i]; var b = boxes[j];
                if (a[0] - gap <= b[2] && b[0] - gap <= a[2] && a[1] - gap <= b[3] && b[1] - gap <= a[3]) {
                    boxes[i] = new[] { Math.Min(a[0], b[0]), Math.Min(a[1], b[1]), Math.Max(a[2], b[2]), Math.Max(a[3], b[3]) };
                    boxes.RemoveAt(j); merged = true;
                }
            }
        }
        return boxes.Where(b => (b[2] - b[0]) * (b[3] - b[1]) > 64).OrderBy(b => b[1] / 60).ThenBy(b => b[0]).ToList();
    }

    /// Draws pixel text from row strings ('#' filled) at scale s with bevel, 1px outline and drop shadow.
    public static void Stamp(int[] px, int w, int h, string[] rows, int ox, int oy, int s, int face, int light, int dark, int line, int shadow) {
        int gw = rows.Max(r => r.Length), gh = rows.Length;
        var mask = new bool[(gw * s) * (gh * s)];
        int mw = gw * s;
        for (int gy = 0; gy < gh; gy++) for (int gx = 0; gx < rows[gy].Length; gx++) if (rows[gy][gx] == '#')
            for (int j = 0; j < s; j++) for (int i = 0; i < s; i++) mask[(gy * s + j) * mw + gx * s + i] = true;
        int mh = gh * s;
        Func<int, int, bool> on = (x, y) => x >= 0 && y >= 0 && x < mw && y < mh && mask[y * mw + x];
        Action<int, int, int> put = (x, y, c) => { int X = ox + x, Y = oy + y; if (X >= 0 && Y >= 0 && X < w && Y < h) px[Y * w + X] = c; };
        for (int y = -2; y < mh + 3; y++) for (int x = -2; x < mw + 3; x++) if (on(x - 1, y - 2) && !on(x, y)) put(x, y, shadow);
        for (int y = -1; y < mh + 1; y++) for (int x = -1; x < mw + 1; x++) {
            if (on(x, y)) continue;
            bool near = false;
            for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) if (on(x + dx, y + dy)) near = true;
            if (near) put(x, y, line);
        }
        for (int y = 0; y < mh; y++) for (int x = 0; x < mw; x++) if (on(x, y)) {
            int c = face;
            if (!on(x, y - 1)) c = light; else if (!on(x, y + 1)) c = dark;
            put(x, y, c);
        }
    }
}

public static class PixPaint {
    /// Rows of palette keys ('.' transparent) into ARGB pixels.
    public static int[] Paint(string[] rows, string keys, int[] colors, out int w, out int h) {
        w = 0; foreach (var r in rows) w = Math.Max(w, r.Length);
        h = rows.Length;
        var px = new int[w * h];
        for (int y = 0; y < h; y++) for (int x = 0; x < rows[y].Length; x++) {
            int k = keys.IndexOf(rows[y][x]);
            px[y * w + x] = k < 0 ? 0 : colors[k];
        }
        return px;
    }
}
