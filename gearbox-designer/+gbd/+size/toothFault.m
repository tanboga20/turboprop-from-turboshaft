function f = toothFault(res, quick)
%TOOTHFAULT What the teeth of a design do not withstand, whatever oil and finish they get.
%   f = gbd.size.toothFault(res) for a design as gbd.run or gbd.goal.asResult gives it is [] when
%   its teeth hold, or a struct with cause, value and limit of the first that fails:
%     'case_depth'   the hard layer has to reach deeper under the contact (gbd.prod.neededDepth)
%                    than the process allows for this module and tip (gbd.prod.caseDesign) [mm]
%     'scuffing'     the best estimate of the temperature between the teeth is above the mean
%                    scuffing temperature of the oil, at take-off or at the largest short-time
%                    torque, with all that oil and finish can do (gbd.size.scuffing); value is the
%                    room left, limit 1. The worst case alone is no fault: it is not certain
%   f = gbd.size.toothFault(res, true) leaves the network of temperatures out. Its teeth are as
%   cold as the oil, which no tooth is: what fails there fails with every temperature.

f = [];
in = gbd.calc.shared.standard('heat');
for s = gbd.calc.heat.designSets(res)
    v = in;
    for k = reshape(fieldnames(s.values), 1, [])
        v.(k{1}) = s.values.(k{1});
    end
    c = gbd.calc.heat.compute(v).checks;
    c = c(strcmp({c.id}, 'depth_load') & strcmp({c.state}, 'finding'));
    if ~isempty(c)
        f = struct('cause', 'case_depth', 'value', c.limit, 'limit', c.value);
        return
    end
end
most = struct('flow', 1.5, 'colder_K', 20, 'Ra_um', 0.2, 'oil', '');
if nargin > 1 && quick
    S = coldRoom(res, most);
else
    S = contact(res, most).S(1);
end
if S < 1
    f = struct('cause', 'scuffing', 'value', S, 'limit', 1);
end
end

function S = coldRoom(res, oil)
% The room of the pair nearest to scuffing [-] with teeth as cold as the oil at the inlet.
S = Inf;
k = max(1, res.R.in.K_over);
F = gbd.therm.oilFlows(res);
T_S = gbd.therm.oilLimits(F.oil).T_scuff;
eta = gbd.calc.shared.oil(F.oil, F.T_feed).eta;
for m = gbd.arch.parts(res).meshes
    g = struct('z1', m.z1, 'z2', m.z2, 'mn', m.mn, 'alpha_n', m.alpha_n, 'beta', m.beta, 'b', m.b, 'x1', 0, 'x2', 0, ...
        'internal', m.internal, 'da1', [], 'da2', [], 'K', m.f.Kgam, 'relief', true, 'driver', 1);
    if m.internal
        g.da2 = gbd.calc.planetary.ringTip(m.z1, m.z2, m.mn, m.alpha_n);
    end
    T = gbd.therm.flash(g, m.T1, m.n1, oil.Ra_um, eta).T;
    if strcmp(m.tag, 'sp')                  % the planet can be gear 1, which the sun drives
        g.driver = 2;
        T = min(T, gbd.therm.flash(g, m.T1, m.n1, oil.Ra_um, eta).T);
    end
    x = gbd.therm.overtorque(k, F.T_feed - oil.colder_K, 0, T, T_S);
    S = min(S, x(1));
end
end
