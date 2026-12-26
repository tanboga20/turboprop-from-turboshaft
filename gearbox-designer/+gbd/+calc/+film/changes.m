function c = changes(m, oil, T_oil, T_teeth, T_S)
%CHANGES What cools the contact of a mesh, and by how much.
%   c = gbd.calc.film.changes(m, oil, T_oil, T_teeth, T_S) for the mesh m
%   (gbd.calc.film.meshOf), its oil (an id of gbd.calc.shared.oil) at T_oil [°C], the temperature
%   of its teeth T_teeth [°C], [mid worst], and the mean scuffing temperature T_S [°C] is a struct
%   array, one element per change that is still open, in the order a designer tries them:
%     id       'relief'   tip relief, for teeth without
%              'finish'   smoother flanks, Ra 0.2 µm: superfinished
%              'module'   the next smaller module with the same diameters and width
%              'width'    teeth a tenth wider
%              'oil'      oil 10 K cooler. It comes last: the heat stays the same and the
%                         aircraft pays for it with a larger cooler
%              'together' relief and finish together, with the module when they are not enough;
%                         only when no single change is enough
%              'ep'       a gearbox oil that resists scuffing better (DOD-PRF-85734); only when
%                         the changes before are not enough
%              'all'      that oil and the changes together; only when neither is enough alone
%     value    what is changed to: 0.2 µm, the module or the width [mm], 10 K; NaN otherwise
%     T        the temperature between the teeth after it [°C], best estimate
%     q        its verdict, gbd.therm.scuff
%     enough   true when the verdict is 'pass'
%   The teeth keep their temperature, and with cooler oil they get cooler by as much. Less
%   friction cools the teeth too, which is not counted. A smaller module weakens the tooth root,
%   which must be checked again.

GOOD = 'dod85734';
now = verdict(m, oil, T_oil, T_teeth, T_S);
c = struct('id', {}, 'value', {}, 'T', {}, 'q', {}, 'enough', {});
if strcmp(now.state, 'not_evaluated')
    return
end
all = m;
open_ = 0;                                  % free changes still open
if ~m.relief
    q = m;
    [q.relief, all.relief] = deal(true);
    open_ = open_ + 1;
    add('relief', NaN, verdict(q, oil, T_oil, T_teeth, T_S));
end
if m.Ra > 0.2
    q = m;
    [q.Ra, all.Ra] = deal(0.2);
    open_ = open_ + 1;
    add('finish', 0.2, verdict(q, oil, T_oil, T_teeth, T_S));
end
mn = nextModule(m.mn);
fine = [];
if ~isnan(mn) && round(m.z2 * m.mn / mn) > round(m.z1 * m.mn / mn)
    add('module', mn, verdict(finer(m, mn), oil, T_oil, T_teeth, T_S));
    fine = finer(all, mn);
end
q = m;
q.b = 1.1 * m.b;
add('width', q.b, verdict(q, oil, T_oil, T_teeth, T_S));
add('oil', 10, verdict(m, oil, T_oil - 10, T_teeth - 10, T_S));
if strcmp(now.state, 'pass') || any([c.enough])
    return
end
if open_ > 0
    if ~isempty(fine) && (open_ == 1 || ~strcmp(verdict(all, oil, T_oil, T_teeth, T_S).state, 'pass'))
        all = fine;
    end
    if open_ > 1 || ~isempty(fine)
        add('together', NaN, verdict(all, oil, T_oil, T_teeth, T_S));
    end
end
better = gbd.therm.oilLimits(GOOD).T_scuff;
if ~any([c.enough]) && better > T_S
    add('ep', NaN, verdict(m, GOOD, T_oil, T_teeth, better));
    if ~c(end).enough
        add('all', NaN, verdict(all, GOOD, T_oil, T_teeth, better));
    end
end

    function add(id, value, r)
        if ~strcmp(r.state, 'not_evaluated')
            c(end + 1) = struct('id', id, 'value', value, 'T', r.contact(1), 'q', r, 'enough', strcmp(r.state, 'pass'));
        end
    end
end

function r = verdict(m, oil, T_oil, T_teeth, T_S)
r = gbd.therm.scuff(gbd.therm.flash(m, m.T1, m.n1, m.Ra, gbd.calc.shared.oil(oil, T_oil).eta).T, T_teeth, T_S);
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
