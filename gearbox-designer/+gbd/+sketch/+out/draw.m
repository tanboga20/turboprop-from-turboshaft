function draw(g, W, shift)
%DRAW A page on a .NET drawing surface: a picture or a sheet in a printer.
%   gbd.sketch.out.draw(g, W, shift): g a System.Drawing.Graphics, W of
%   gbd.sketch.out.page, shift [x y] mm from the upper left corner of the paper to the
%   point where the surface begins (a printer begins inside its margins). The surface is
%   asked to count in millimetres, so that a millimetre of W is one on the paper whatever
%   the resolution.

g.PageUnit = System.Drawing.GraphicsUnit.Millimeter;
g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
arial = System.Drawing.FontFamily('Arial');
upright = System.Drawing.FontStyle.Regular;
ascent = double(arial.GetCellAscent(upright)) / double(arial.GetEmHeight(upright));
at = @(xy) single([xy(1) - shift(1), W.size(2) - xy(2) - shift(2)]);
for q = W.items
    rgb = int32(round(255 * q.rgb));
    ink = System.Drawing.Color.FromArgb(rgb(1), rgb(2), rgb(3));
    shape = System.Drawing.Drawing2D.GraphicsPath();
    if strcmp(q.kind, 'text')
        size1 = q.h * 2048 / 1467;
        shape.AddString(q.s, arial, int32(0), single(size1), System.Drawing.PointF(single(0), ...
            single(-ascent * size1)), System.Drawing.StringFormat.GenericTypographic);
        p = at(q.p);
        place = System.Drawing.Drawing2D.Matrix();
        place.Translate(p(1), p(2));
        place.Rotate(single(-q.a));
        shape.Transform(place);
        brush = System.Drawing.SolidBrush(ink);
        g.FillPath(brush, shape);
        brush.Dispose();
    else
        outline(shape, q.P, at);
        pen = System.Drawing.Pen(ink, single(q.lw));
        pen.StartCap = System.Drawing.Drawing2D.LineCap.Round;
        pen.EndCap = System.Drawing.Drawing2D.LineCap.Round;
        pen.LineJoin = System.Drawing.Drawing2D.LineJoin.Round;
        if ~isempty(q.dash)
            pen.DashPattern = NET.convertArray(single(q.dash / q.lw), 'System.Single');
        end
        g.DrawPath(pen, shape);
        pen.Dispose();
    end
    shape.Dispose();
end
end

function outline(shape, P, at)
% The pieces put into the path, one that does not go on from the last as a new figure.
last = [NaN NaN];
first = last;
for k = 1:size(P, 1)
    p = P(k, :);
    if ~(norm(p(1:2) - last) <= 1e-6)
        shape.StartFigure();
        first = p(1:2);
    end
    if p(7) == 0
        a = at(p(1:2));
        b = at(p(3:4));
        shape.AddLine(a(1), a(2), b(1), b(2));
    else
        a = at(p(5:6) + p(7) * [-1 1]);
        shape.AddArc(a(1), a(2), single(2 * p(7)), single(2 * p(7)), single(-p(8)), single(-p(9)));
    end
    last = p(3:4);
    if norm(last - first) <= 1e-6
        shape.CloseFigure();
        last = [NaN NaN];
    end
end
end
