function seg = offsetPath(seg, t)
%OFFSETPATH A convex outline (gbd.cad.hullOutline) moved outwards by t [mm].
%   Lines move along their outward normal, arcs keep their centre. A negative t moves the
%   outline inwards, by less than its smallest radius.

for k = 1:numel(seg)
    p = seg(k).p;
    if strcmp(seg(k).type, 'arc')
        v = p - seg(k).c;
        seg(k).p = seg(k).c + v * (1 + t / hypot(v(1, 1), v(1, 2)));
    else
        d = diff(p);
        n = hypot(d(1), d(2));
        if n > 0
            seg(k).p = p + t * [d(2), -d(1)] / n;
        end
    end
end
end
