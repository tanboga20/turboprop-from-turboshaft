function s = scuffing(res, out)
%SCUFFING The smallest change of oil and finish that keeps the teeth of a design from scuffing.
%   s = gbd.size.scuffing(res, out) for a design and its temperature page out
%   (gbd.calc.thermal.compute) tries, in this order (data/audit/cures.csv),
%     1. more oil at the tooth meshes: 1.25 and 1.5 times what their heat asks for,
%     2. colder oil at the inlet: 10 and 20 K, which the cooler of the aircraft must give,
%     3. both, the most of each,
%     4. flanks of Ra 0.2 µm on top, superfinished.
%   Each is a calculation of all temperatures (gbd.calc.thermal.worstTeeth). The strongest comes first: when it is
%   not enough, no smaller one is tried and nothing changes. The gearbox oil DOD-PRF-85734 is
%   then tried with it, only to be offered, because the engine may share its oil. The limits
%   1.5 and 20 K are the reach of the published examples of the app's check of scuffing.
%   s has the fields
%     oil      the change that passes, as gbd.size.oilOf, [] when nothing is needed or enough
%     tried    a row per calculation: struct array flow, colder_K, Ra_um, oil, T, limit [°C] of
%              the worst pair in the worst case, and pass
%     offer    the row of the gearbox oil when only that passes, else []
%     Q        the flow the oil system needs before and after [L/min]
%     UA       the conductance of the cooler before and after [W/K]

s = struct('oil', [], 'tried', row(gbd.size.oilOf(res), out), 'offer', [], 'Q', NaN(1, 2), 'UA', NaN(1, 2));
[Q, UA] = after(res);
[s.Q, s.UA] = deal([Q, Q], [UA, UA]);
if s.tried.pass || isnan(s.tried.T)
    return
end
blank = struct('flow', 1, 'colder_K', 0, 'Ra_um', NaN, 'oil', '');
most = with('flow', 1.5, 'colder_K', 20, 'Ra_um', 0.2);
if ~try_(most).pass
    offer = most;
    offer.oil = 'dod85734';
    offer = try_(offer);
    if offer.pass
        s.offer = offer;
    end
    return
end
for step = {'flow', 1.5, 1.25; 'colder_K', 20, 10}.'     % all of one, then half of it
    [whole, half] = deal(with(step{1:2}), with(step{[1 3]}));
    if try_(whole).pass
        s.oil = whole;
        if try_(half).pass
            s.oil = half;
        end
        break
    end
end
if isempty(s.oil)
    s.oil = with('flow', 1.5, 'colder_K', 20);
    if ~try_(s.oil).pass
        s.oil = most;
    end
end
own = res;
own.R.sized.oil = s.oil;
[s.Q(2), s.UA(2)] = after(own);

    function x = with(varargin)
        x = blank;
        for i = 1:2:numel(varargin)
            x.(varargin{i}) = varargin{i + 1};
        end
    end

    function r = try_(oil)
        q = res;
        q.R.sized.oil = oil;
        t = heat(q, true);
        r = row(oil, struct('checks', struct('id', {})));
        r.pass = ~isempty(t) && strcmp(t.state, 'pass');
        if ~isempty(t) && ~strcmp(t.state, 'not_evaluated')
            [r.T, r.limit] = deal(t.hi, t.limit);
            if strcmp(t.state, 'finding')
                [r.T, r.limit] = deal(t.mid, t.mean);
            end
        end
        s.tried(end + 1) = r;
    end
end

function r = row(oil, out)
% One calculation: what was changed and the worst pair of teeth.
c = out.checks(strcmp({out.checks.id}, 'scuffing'));
r = struct('flow', oil.flow, 'colder_K', oil.colder_K, 'Ra_um', oil.Ra_um, 'oil', oil.oil, ...
    'T', NaN, 'limit', NaN, 'pass', true);
if ~isempty(c)
    [r.T, r.limit, r.pass] = deal(c.value, c.limit, strcmp(c.state, 'pass'));
end
end

function [Q, UA] = after(res)
% The flow and the cooler of the oil system of a design.
F = gbd.therm.oilFlows(res);
Q = F.Q_Lmin;
out = gbd.calc.lube.compute(F.lube);
UA = out.rows(strcmp({out.rows.id}, 'UA')).value;
end
