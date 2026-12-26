function E = evaluate(characteristic, m)
%EVALUATE A measured deviation against its tolerance, with the bonus and virtual size.
%   E = gbd.calc.gdt.evaluate(characteristic, m), with the fields of m [mm]:
%     t               the tolerance in the frame
%     zone            'dia' or 'width'
%     modifier        'none', 'mmc' or 'lmc'
%     feature         'hole' (internal), 'shaft' (external) or 'surface' (no size)
%     dmin, dmax, d   the limits of size and the measured size (not read for 'surface')
%     dx, dy          position: the measured centre from its theoretical place (dx alone,
%                     along the tolerance, for a width)
%     dev             any other characteristic: the deviation measured
%   E has the fields [mm]
%     deviation  position: 2 hypot(dx, dy), or 2 |dx| for a width; otherwise dev
%     mms, lms   maximum and least material size: dmin and dmax of a hole, the other way
%                round for a shaft; NaN for a surface
%     sizeOk     true when dmin <= d <= dmax (true for a surface)
%     bonus      M: |d - mms|, L: |d - lms|; 0 without M or L and for a size outside its
%                limits
%     allowed    t + bonus
%     virtual    M: mms + t for a shaft, mms - t for a hole; L: lms - t for a shaft,
%                lms + t for a hole; NaN without M or L
%     ok         deviation <= allowed
%   An unknown (NaN) input gives NaN where it is used. The results are rounded to 1e-9
%   mm, so that a deviation equal to its tolerance passes.
%   Sources: GD&T Basics, True Position, Maximum and Least Material Condition, Virtual
%   Condition (gdandtbasics.com, read 2026-12-21); NISTIR 4744 (1992), 2.1 and 4.1.

clean = @(x) round(x, 9);
if ~strcmp(characteristic, 'position')
    E.deviation = m.dev;
elseif strcmp(m.zone, 'dia')
    E.deviation = clean(2 * hypot(m.dx, m.dy));
else
    E.deviation = clean(2 * abs(m.dx));
end

[E.mms, E.lms, E.sizeOk] = deal(NaN, NaN, true);
outward = 1;                            % more material makes a shaft larger
if strcmp(m.feature, 'hole')
    [E.mms, E.lms, outward] = deal(m.dmin, m.dmax, -1);
elseif strcmp(m.feature, 'shaft')
    [E.mms, E.lms] = deal(m.dmax, m.dmin);
end
if ~strcmp(m.feature, 'surface')
    E.sizeOk = m.d >= m.dmin && m.d <= m.dmax;
end

[E.bonus, E.virtual] = deal(0, NaN);
if ~strcmp(m.modifier, 'none')
    if strcmp(m.modifier, 'mmc')
        from = E.mms;
        E.virtual = clean(from + outward * m.t);
    else
        from = E.lms;
        E.virtual = clean(from - outward * m.t);
    end
    if E.sizeOk || any(isnan([m.d, m.dmin, m.dmax]))
        E.bonus = clean(abs(m.d - from));
    end
end
E.allowed = clean(m.t + E.bonus);
E.ok = E.deviation <= E.allowed;
end
