function s = scuffing(res)
%SCUFFING The smallest change of oil and finish that keeps the teeth of a design from scuffing.
%   s = gbd.size.scuffing(res) for a design with its bearings (gbd.size.running) tries, in this
%   order (data/audit/cures.csv),
%     1. more oil at the tooth meshes: 1.25 and 1.5 times what their heat asks for,
%     2. colder oil at the inlet: 10 and 20 K, which the cooler of the aircraft must give,
%     3. both, the most of each,
%     4. flanks of Ra 0.2 µm on top, superfinished.
%   The teeth are judged at take-off and at the largest short-time torque of the engine, in the
%   best estimate and in the worst case (private function contact). Each is a calculation of all
%   temperatures (gbd.calc.thermal.worstTeeth). The strongest comes first and says what can be
%   reached: the worst case at both torques, else the worst case at take-off, else the best
%   estimate. The smallest change that reaches the same is taken, none where the design has it
%   already. Where the worst case fails at the short-time torque, the gearbox oil DOD-PRF-85734 is
%   tried with the strongest change, only to be offered, because the engine may share its oil. Teeth
%   whose best estimate fails with the strongest change need other teeth (gbd.size.otherTeeth). The
%   limits 1.5 and 20 K are the reach of the published examples of the app's check of scuffing.
%   s has the fields
%     oil      the change that is taken, as gbd.size.oilOf, [] when none is needed or enough
%     tried    a row per calculation (contact), the first without a change
%     taken    the index in tried of the oil the design has
%     offer    the row of the gearbox oil when only that holds in the worst case, else []
%     Q        the flow the oil system needs before and after [L/min]
%     UA       the conductance of the cooler before and after [W/K]

blank = struct('flow', 1, 'colder_K', 0, 'Ra_um', NaN, 'oil', '');
s = struct('oil', [], 'tried', contact(res, gbd.size.oilOf(res)), 'taken', 1, 'offer', [], ...
    'Q', NaN(1, 2), 'UA', NaN(1, 2));
[Q, UA] = after(res);
[s.Q, s.UA] = deal([Q, Q], [UA, UA]);
if s.tried.pass || isnan(s.tried.T)
    return
end
most = with('flow', 1.5, 'colder_K', 20, 'Ra_um', 0.2);
top = try_(most);
if ~top.pass
    offer = most;
    offer.oil = 'dod85734';
    offer = contact(res, offer);
    if offer.pass
        s.offer = offer;
    end
end
aim = {'pass', 'steady', 'best'};
aim = aim(cellfun(@(a) top.(a), aim));
if isempty(aim) || s.tried(1).(aim{1})
    return
end
aim = aim{1};
for step = {'flow', 1.5, 1.25; 'colder_K', 20, 10}.'     % all of one, then half of it
    [whole, half] = deal(with(step{1:2}), with(step{[1 3]}));
    if try_(whole).(aim)
        take(whole);
        if try_(half).(aim)
            take(half);
        end
        break
    end
end
if isempty(s.oil)
    both = with('flow', 1.5, 'colder_K', 20);
    if try_(both).(aim)
        take(both);
    else
        s.oil = most;
        s.taken = 2;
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
        r = contact(res, oil);
        s.tried(end + 1) = r;
    end

    function take(oil)
        % The change oil, the last one tried.
        [s.oil, s.taken] = deal(oil, numel(s.tried));
    end
end

function [Q, UA] = after(res)
% The flow and the cooler of the oil system of a design; UA is NaN when no cooler can be sized.
F = gbd.therm.oilFlows(res);
Q = F.Q_Lmin;
out = gbd.calc.lube.compute(F.lube);
UA = [out.rows(strcmp({out.rows.id}, 'UA')).value, NaN];
UA = UA(1);
end
