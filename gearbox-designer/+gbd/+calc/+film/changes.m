function c = changes(m, T_b, limit)
%CHANGES What lowers the scoring index of a mesh, and by how much.
%   c = gbd.calc.film.changes(m, T_b, limit) for the mesh m (gbd.calc.film.path, with Ra), the
%   temperature T_b [°C] of gbd.calc.film.index and the highest index allowed limit [°C] is a
%   struct array, one element per change that is still open, in the order a designer tries them:
%     id       'relief'   tip relief, for teeth without
%              'finish'   smoother flanks, Ra 0.2 µm: superfinished
%              'module'   the next smaller module with the same diameters and width
%              'width'    teeth a tenth wider
%              'oil'      oil 10 K cooler. It comes last: the heat stays the same and the
%                         aircraft pays for it with a larger cooler
%              'together' relief and finish together, with the module when they are not enough;
%                         only when no single change is enough
%     value    what is changed to: 0.2 µm, the module or the width [mm], 10 K; NaN otherwise
%     T        the index after it [°C]
%     enough   true when T is within limit
%   A smaller module weakens the tooth root, which must be checked again.

now = gbd.calc.film.index(m, T_b);
c = struct('id', {}, 'value', {}, 'T', {}, 'enough', {});
if ~now.ok
    return
end
all = m;
open_ = 0;                                  % free changes still open
if ~m.relief
    q = m;
    [q.relief, all.relief] = deal(true);
    open_ = open_ + 1;
    add('relief', NaN, q, T_b);
end
if m.Ra > 0.2
    q = m;
    [q.Ra, all.Ra] = deal(0.2);
    open_ = open_ + 1;
    add('finish', 0.2, q, T_b);
end
mn = nextModule(m.mn);
fine = [];
if ~isnan(mn) && round(m.z2 * m.mn / mn) > round(m.z1 * m.mn / mn)
    add('module', mn, finer(m, mn), T_b);
    fine = finer(all, mn);
end
q = m;
q.b = 1.1 * m.b;
add('width', q.b, q, T_b);
add('oil', 10, m, T_b - 10);
if now.T > limit && ~any([c.enough]) && open_ > 0
    if ~isempty(fine) && (open_ == 1 || gbd.calc.film.index(all, T_b).T > limit)
        all = fine;
    end
    if open_ > 1 || ~isempty(fine)
        add('together', NaN, all, T_b);
    end
end

    function add(id, value, q, T)
        r = gbd.calc.film.index(q, T);
        if r.ok
            c(end + 1) = struct('id', id, 'value', value, 'T', r.T, 'enough', r.T <= limit);
        end
    end
end

function q = finer(m, mn)
% The mesh with the module mn, its diameters kept as closely as whole teeth allow. Tips that were
% given keep their height in modules, so that a shortened ring stays shortened.
q = m;
q.z1 = round(m.z1 * m.mn / mn);
q.z2 = round(m.z2 * m.mn / mn);
q.mn = mn;
sgn = 1 - 2 * m.internal;
d = @(z, mn) z * mn / cosd(m.beta);
if ~isempty(m.da1)
    q.da1 = d(q.z1, mn) + (m.da1 - d(m.z1, m.mn)) * mn / m.mn;
end
if ~isempty(m.da2)
    q.da2 = d(q.z2, mn) + sgn * abs(m.da2 - d(m.z2, m.mn)) * mn / m.mn;
end
end

function mn = nextModule(mn)
% The next smaller module of ISO 54 (series 1 and 2); NaN below the smallest.
list = [1, 1.125, 1.25, 1.375, 1.5, 1.75, 2, 2.25, 2.5, 2.75, 3, 3.5, 4, 4.5, 5, 5.5, 6, 7, 8, 9, 10, 11, 12, 14, 16, 18, 20];
k = find(list < mn - 1e-6, 1, 'last');
if isempty(k)
    mn = NaN;
else
    mn = list(k);
end
end
