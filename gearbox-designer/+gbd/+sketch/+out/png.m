function dpi = png(file, W)
%PNG A page as a picture.
%   dpi = gbd.sketch.out.png(file, W), W of gbd.sketch.out.page, writes the file whole or not
%   at all (gbd.io.writeAtomic) and gives its resolution in dots per inch, which the file
%   states too: a program that heeds it shows the sheet in its true size. It is 300, on a
%   sheet with more than PIXELS dots at that 200 or 150: assumption of the app, 300 is what
%   a printer shows, and a picture of A0 at 300 would need more than half a gigabyte.

PIXELS = 36e6;
for dpi = [300 200 150]
    wide = int32(round(W.size / 25.4 * dpi));
    if prod(double(wide)) <= PIXELS
        break
    end
end
NET.addAssembly('System.Drawing');
picture = System.Drawing.Bitmap(wide(1), wide(2), System.Drawing.Imaging.PixelFormat.Format24bppRgb);
done = onCleanup(@() picture.Dispose());
picture.SetResolution(single(dpi), single(dpi));
g = System.Drawing.Graphics.FromImage(picture);
g.Clear(System.Drawing.Color.White);
gbd.sketch.out.draw(g, W, [0 0]);
g.Dispose();
gbd.io.writeAtomic(file, @(tmp) picture.Save(tmp, System.Drawing.Imaging.ImageFormat.Png));
end
