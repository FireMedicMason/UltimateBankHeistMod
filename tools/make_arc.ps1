# Writes scripts\lib\vault_drill_arc.png: a short piece of the level arc (PIECE of the circle) at 256 places
# round the ring (16x16 cells of 128 px), frame i centred i/256 clockwise from the top. The mod overlaps
# pieces to make the zone: the game stretches a turned sprite, so the turns are drawn here. White takes
# the draw colour. Run: powershell -File tools\make_arc.ps1
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class ArcSheet {
    public static void Save(string path) {
        const int Cell = 128, Cols = 16, Frames = 256, AA = 4;
        const int Width = Cell * Cols, Height = Cell * (Frames / Cols);
        const double Outer = 62, Inner = Outer - 3.5 * Outer / 57.25; // 3.5 thick at radius 55.5 on screen
        byte[] data = new byte[Width * Height * 4];
        const double Half = 0.05 * Math.PI; // PIECE = 0.05, the smallest zone
        for (int i = 0; i < Frames; i++) {
            double middle = i / (double)Frames * 2 * Math.PI;
            for (int py = 0; py < Cell; py++) for (int px = 0; px < Cell; px++) {
                int hit = 0;
                for (int s = 0; s < AA * AA; s++) {
                    double x = px + (s % AA + 0.5) / AA - Cell / 2, y = py + (s / AA + 0.5) / AA - Cell / 2;
                    double r = Math.Sqrt(x * x + y * y);
                    if (r <= Outer && r >= Inner && Math.Abs(Math.IEEERemainder(Math.Atan2(x, -y) - middle, 2 * Math.PI)) <= Half) hit++;
                }
                if (hit == 0) continue;
                int at = ((i / Cols * Cell + py) * Width + (i % Cols) * Cell + px) * 4;
                data[at] = data[at + 1] = data[at + 2] = 255;
                data[at + 3] = (byte)Math.Round(255.0 * hit / (AA * AA));
            }
        }
        using (var bmp = new Bitmap(Width, Height, PixelFormat.Format32bppArgb)) {
            var bits = bmp.LockBits(new Rectangle(0, 0, Width, Height), ImageLockMode.WriteOnly, bmp.PixelFormat);
            Marshal.Copy(data, 0, bits.Scan0, data.Length);
            bmp.UnlockBits(bits);
            bmp.Save(path, ImageFormat.Png);
        }
    }
}
'@
[ArcSheet]::Save((Join-Path (Split-Path $PSScriptRoot) 'scripts\lib\vault_drill_arc.png'))
