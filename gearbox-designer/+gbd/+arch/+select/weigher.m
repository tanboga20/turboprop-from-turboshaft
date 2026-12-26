function by = weigher(o, code, S, in, built)
%WEIGHER The functions that weigh a design of an architecture run by its drawn parts.
%   by = gbd.arch.select.weigher(o, code, S, in, built): with o.weigh true a struct for
%   gbd.arch.select.weigh with two functions. by.mass is [m, made] = f(L)
%   for a design L of the architecture code in the run on the parameter values S with the inputs
%   in; [] with o.weigh false, so that the run selects by the estimate of its search. o are the
%   options of the run (gbd.arch.select.runOptions); o.pace, when it is given, is called before each
%   design with the number weighed so far. A design is weighed as the app shows it: its shafts
%   are first sized for every condition (gbd.size.shafts, unless S.own_sizes is false), and
%   built(in, L) builds the teeth of L again with the shafts for the inputs in.
%   m is the mass of its drawn parts [kg] (gbd.cad.designMass), NaN for a design whose parts
%   cannot be drawn (the errors gbd:cad:* of the part plan, such as a housing whose walls do not
%   close): such a design is valid, only its drawing is missing. made is a struct with first, the
%   design before its shafts were sized (a search may have built it with the final propeller
%   shaft), L, the sized design with its drawn mass (mass.drawn), sized, what the sizing changed
%   (gbd.size.shafts), and holds, whether every condition of the sizing holds at the end.
%   [m, made] = f(L, true) leaves out a design whose carrier has no room for the propeller shaft
%   that its bearings need (gbd.arch.select.propRoom): made is [] and m NaN, without the time that
%   sizing and drawing take. A design that the weighing and the proof both ask for is weighed once.
%   by.prove is [near, P] = g(L, next), the lightest designs of the arrangement and whether that is
%   proven (gbd.arch.select.prove), L being the lightest by the estimate and next a cell with the
%   designs after it; [] when o.proof is empty or the shafts are not sized. The shafts that a
%   settled design has asked for (S.least_bore) are left out there: they are known for one design
%   only, and without them the answer holds for every round of gbd.size.settle. So it is kept. P gets
%   three fields more: grown, true when S has such shafts, so that
%   P is about the designs before they grew, warm, true when the temperatures of a settled design gave S
%   other materials than a new search has, so that P compares every design with these, and below, the mass
%   o.proof.below [kg] of the lightest design of the architectures before this one (Inf without one).

by = [];
if ~o.weigh
    return
end
sizes = ~isfield(S, 'own_sizes') || S.own_sizes;
room = gbd.arch.select.propRoom(code, S, in, built);
n = 0;
done = struct('S', {}, 'bare', {}, 'own', {}, 'm', {}, 'made', {});     % the designs weighed so far
pace = o.pace;                                         % not read out of o each time: that costs 6 ms and more
paced = ~isempty(pace);
by = struct('mass', @weighed, 'prove', []);
if ~isempty(o.proof) && sizes
    by.prove = @proven;
end

    function [near, P] = proven(L, next)
        [plain, asked] = deal(S, {});
        if isfield(S, 'least_bore')
            asked = intersect({'inp', 'mid', 'inter', 'prop'}, fieldnames(S.least_bore));
            plain.least_bore = rmfield(S.least_bore, asked);
        end
        space = gbd.arch.select.propRoom(code, plain, in, built);
        told = n;
        how = struct('first', isempty(o.wide), 'work', o.proof.work, 'below', o.proof.below, ...
            'worth', o.proof.worth, 'pace', []);
        key = {o.proof.key, how, gbd.arch.select.idOf(L)};
        how.next = next;
        if paced
            how.pace = @further;
        end
        [near, P] = gbd.calc.shared.remember(['proof_' code], key, ...
            @() gbd.arch.select.prove(code, plain, in, L, struct('mass', @plainly, 'drawn', @drawn), how), 2);
        n = told;                                      % the weighing counts on from the proof
        if ~isempty(asked)                             % the others would have to be sized again
            near = near(1:min(end, 5));
        end
        [P.grown, P.warm, P.below] = deal(~isempty(asked), othersNow(S), o.proof.below);

        function further(k)
            told = max(told, n + k);
            pace(told);
        end

        function [m, made] = plainly(x, roomy)
            [m, made] = deal(NaN, []);
            if nargin < 2 || ~roomy || space(x) > 0
                [m, made] = ofInputs(plain, x);
            end
        end
    end

    function [m, made] = weighed(L, roomy)
        if nargin > 1 && roomy && sizes && room(L) == 0
            [m, made] = deal(NaN, []);
            return
        end
        if paced
            pace(n);
        end
        n = n + 1;
        [m, made] = ofInputs(S, L);
    end

    function [m, made] = ofInputs(S, L)
        bare = L;
        bare.mass.drawn = NaN;                          % the one thing that weighing adds to a design
        for d = done
            if isequaln(bare, d.bare) && isequaln(S, d.S)
                [m, made] = deal(d.m, d.made);
                if d.own
                    made.first = L;
                end
                return
            end
        end
        made = struct('first', L, 'L', L, 'sized', [], 'holds', true);
        own = true;                                     % first is L as it came
        now = in;
        if sizes
            if any(strcmp(code, {'M1', 'M2', 'M4'}))    % a search may have built it with the final propeller shaft
                plain = built(in, L);
                if ~isempty(plain)
                    if isfield(L, 'stage')
                        plain.stage = L.stage;
                    end
                    [made.first, own] = deal(plain, false);
                end
            end
            [made.L, made.sized] = gbd.size.shafts(code, S, in, made.first, @(x) built(x, L));
            made.holds = made.sized.holds;
            if ~isempty(fieldnames(made.sized.shafts))
                now.sized = made.sized.shafts;
            end
        end
        m = drawn(struct('ok', true, 'arch', code, 'params', S, 'R', struct('in', now, 'best', made.L)));
        made.L.mass.drawn = m;
        done(end + 1) = struct('S', S, 'bare', bare, 'own', own, 'm', m, 'made', made);
    end
end

function m = drawn(res)
try
    m = gbd.cad.designMass(res, gbd.cad.partPlan(res, struct('weigh', true))).drawn;
catch err
    if ~startsWith(err.identifier, 'gbd:cad:')
        rethrow(err)
    end
    m = NaN;
end
end

function tf = othersNow(S)
% Whether the temperatures of a settled design (S.mat_seen) change the materials that S chooses.
tf = false;
if isfield(S, 'mat_seen')
    grade = @(S) structfun(@(m) {m.grade}, gbd.mat.choose(S));
    tf = ~isequal(grade(S), grade(rmfield(S, 'mat_seen')));
end
end
