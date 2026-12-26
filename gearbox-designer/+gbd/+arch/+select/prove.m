function [near, P] = prove(code, S, in, first, by, o)
%PROVE The lightest design of an architecture by its drawn parts, and whether a lighter one is left.
%   [near, P] = gbd.arch.select.prove(code, S, in, first, by, o)
%
%   code is the architecture, S the parameter values and in the sizing inputs of its run, first the
%   design that is the lightest by its estimate. by has two functions:
%     mass    [m, made] = mass(L): the mass of the drawn parts of a design with its final shafts [kg]
%             and that design (gbd.arch.select.weigher)
%     drawn   m = drawn(res): the mass of the drawn parts of a sized design, given as a run result
%             [kg], NaN when it cannot be drawn
%   o has the fields
%     below   [kg] the drawn mass of the lightest design of the architectures before this one, Inf
%             without one: the search then only looks for designs lighter than that
%     next    a cell with the designs that follow first in the order of the estimate, {} for none
%     first   true for the space of a run with one width ratio (gbd.goal.search)
%     worth   the share by which a design has to be lighter to be looked for: 0 for the complete proof
%     work    how much work this may take (gbd.goal.search). It is counted, not timed, so that the same
%             inputs give the same design on every computer
%     pace    f(n), called while it works, n the designs drawn; an error it raises ends it. [] for none
%
%   First the next designs by the estimate are weighed, NEXT of them at most. It ends where the estimate is more
%   than NEAR above the lightest one. After a lighter arrangement it does not end there, since no search looks
%   for the lightest one and the final shafts can change their order (M3 of the TWD-10B: by -0.8 to 1.2 kg).
%   After the first eight designs (FEW) it ends where one is more than BESIDE above the lighter arrangement,
%   once it grows as little by its final shafts as the best of those weighed. The lightest one drawn was among
%   them (T56: the 4th, 280.3 kg, the first by the estimate 288.1 kg; TWD-10B: the 3rd). The complete proof
%   weighs all of these. Then a search takes the designs in the order of the least mass that each could have
%   with the lightest shafts its loads allow (gbd.goal.bound, lean). Those that could be lighter get their final
%   shafts, and the lightest of these are drawn. When nothing lighter than below is found, the arrangement is
%   only shown beside a lighter one: with the lightest of the designs weighed first, whose masses are not
%   compared with those of the designs left. The queue of the search holds estimates (gbd.arch.select.proofMass)
%   and the designs are compared by their drawn parts: the parts of a design weigh at least the share s of its
%   estimate. s is the smallest share of the designs weighed first, less SPREAD of gbd.arch.select.proofMass.
%   This is an assumption, which MassModelTest measures on 45 designs of every arrangement for six engines. A
%   design drawn lighter than its share corrects s, and the search starts again.
%
%   near is a cell with the lightest design found and those drawn that hold and are at most BESIDE heavier,
%   MOST at the most, the lightest first; first and next as they came, the others as the search built them, with
%   the field stage. P is a struct with
%     proven  true when no design is left that could be lighter than the lightest one found; with a
%             lighter design below it is false, and left tells whether one below that is left. Only with
%             worth 0
%     within  true when no design is left that could be lighter by more than the share worth, than the
%             lightest one found or, with a lighter design below, than that
%     kg      [kg] the drawn mass of the lightest one, NaN when none could be drawn
%     left    [kg] what a design that was not looked at weighs at least
%     n, sized, built   how many designs it drew, sized and built
%     work    how much work the search took, without the designs weighed first

TURNS = 3;                                             % so often s is corrected
[NEAR, NEXT, FEW] = deal(0.005, 12, 7);
[BESIDE, MOST] = deal(0.03, 12);
near = {};
pace = o.pace;                                         % not read out of o each time: o also holds designs
[kg, made] = by.mass(first);
P = struct('proven', false, 'within', false, 'kg', kg, 'left', 0, 'n', 1, 'sized', 1, 'built', 0, 'work', 0);
if isnan(kg)                                           % nothing to compare with
    return
end
seen = containers.Map({keyOf(made.L)}, {kg});
[least, SPREAD] = gbd.arch.select.proofMass(code, made.L, in);
share = kg / least;
grown = kg / first.mass.total;                         % what the final shafts add to an estimate, at the least
[found, masses] = deal({}, []);                        % the designs drawn that hold, and what they weigh
if made.holds
    [found, masses] = deal({first}, kg);
end
weighNext();
least = Inf;
if ~isempty(masses)
    least = min([masses, o.below]);
end
st = [];
if isfield(first, 'stage')
    st = first.stage;
end
res = gbd.goal.asResult(S, code, in, made.L, st);
res.R.sized = made.sized;
res.candidates = struct('code', code, 'status', 'ranked', 'R', res.R);
opt = struct('arch', code, 'reference', struct('r', res, 'choice', [], 'stage', st), 'steps', [], 'others', false, ...
    'final', @weighed, 'first', o.first);
if ~isempty(pace)
    opt.Progress = @(~, ~) pace(double(seen.Count));
end
for turn = 1:TURNS
    s = share - SPREAD;
    now = [];                                          % what weighed said, in the order of E.checked
    [opt.prove, opt.work, opt.worth] = deal((1 - o.worth) * least / s, o.work - P.work, o.worth);
    E = gbd.goal.search(res, gbd.goal.spec(struct(), 'goal', 'mass'), opt);
    [P.sized, P.built, P.work] = deal(P.sized + E.counts.sized, P.built + E.counts.built, P.work + E.counts.work);
    if share - SPREAD >= s
        break
    end
end
[P.n, P.left] = deal(double(seen.Count), E.left * min(s, share - SPREAD));
if isempty(masses) && isempty(E.L)                     % no design holds
    return
end
heavier = isempty(E.L) && least < min([masses, Inf]);  % than below, and nothing lighter than that
P.within = E.proven && share - SPREAD >= s;
P.proven = P.within && o.worth == 0 && ~heavier;
[masses, order] = sort([masses, now]);
found = [found, E.checked];
found = found(order(masses <= masses(1) * (1 + BESIDE)));
P.kg = masses(1);
near = found(1:min(end, MOST));

    function weighNext()
        % Weighs the next designs by the estimate.
        for k = 1:min(numel(o.next), NEXT)
            L = o.next{k};
            m = L.mass.total * ([share, grown] - NEAR);
            if isinf(o.below) && m(1) >= min([masses, Inf]) || o.worth > 0 && k > FEW && max(m) >= (1 + BESIDE) * o.below
                return
            end
            if ~isempty(pace)
                pace(double(seen.Count));
            end
            [m, one] = by.mass(L, true);
            if isempty(one)                            % left out: it cannot hold
                continue
            end
            P.sized = P.sized + 1;
            if isnan(m)                                % it stands with its estimate, as in the weighing
                m = one.L.mass.total;
            end
            seen(keyOf(one.L)) = m;
            share = min(share, m / gbd.arch.select.proofMass(code, one.L, in));
            grown = min(grown, m / L.mass.total);
            if one.holds
                [found{end + 1}, masses(end + 1)] = deal(L, m);
            end
        end
    end

    function [ok, value, why] = weighed(r, value)
        key = keyOf(r.R.best);
        if ~isKey(seen, key)
            seen(key) = by.drawn(r);
        end
        m = seen(key);
        if isnan(m)                                    % it stands with its estimate, as in the weighing
            m = value;
        end
        now(end + 1) = m;
        if m < s * value
            share = min(share, m / value);
        end
        ok = m < least * (1 - 1e-9);
        value = max(value, m / s);
        why = struct('cause', 'mass', 'value', m, 'limit', least);
    end
end

function key = keyOf(L)
key = sprintf('%.12g ', L.mass.total, L.env.D_z, L.env.L_g);
end
