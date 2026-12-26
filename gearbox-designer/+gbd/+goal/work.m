function W = work(proof, codes, needs, full, kind)
%WORK What each step of a search takes on a usual computer, in s.
%   W = gbd.goal.work(proof, codes, needs, full, kind)
%
%   gbd.goal.search counts its work with these numbers and ends by the count, not by the clock: so
%   every computer finds the same design, a fast one sooner and a slow one later. A unit is a
%   second of a usual computer, for every kind of step.
%   codes are the architectures of the search (cellstr), needs the measures a design is
%   compared by, full those of them that take a calculation of their own (cellstr), and kind says
%   what the checks fast and final are: 'app' the quick part of the full check
%   (gbd.goal.quickCheck), 'lasts' gbd.size.lasts, 'agb' the accessory drive (gbd.agb.coupling),
%   '' any other one, taken as quick. proof is true for a proof of the lightest design and
%   for the search of a run itself (options prove and each). Their weights decide what
%   "Calculate" finds, so they stay what they were: they count only what a proof repeats most.
%   W has the fields
%     start             what is prepared before the first step
%     step              one look at the head of the queue
%     open              a tooth set opened into its modules and widths      1xn, one per code
%     built, sized      a design built, one sized with its final shafts     1xn
%     measure           the measures of full of one design                  1xn
%     bounds            the bounds of one tooth set, for each mass step     1xn
%     fast, dry, final  a check of one design                               1xn
%     quick             a check that fails before it plans the parts
%   Measured on 26 December 2026 with 18 searches of the PT6A (M2) and the CT7-9 (M1 and M3), of
%   20 and 120 s each, and with two short ones each of M0 and M4, on a laptop with 16 threads.
%   The whole searches of 120 s took 0.99 to 1.39 times their count. The bounds of M1 and M3
%   were measured together. 'agb' was measured on designs whose parts were known already (0.04
%   and 0.26 s), so its number is an assumption.
CODE = {'M0', 'M1', 'M2', 'M3', 'M4'};
[~, at] = ismember(codes, CODE);
of = @(x) x(at);
none = zeros(1, numel(codes));
if proof
    step = 0.005;
    if any(strcmp(codes, 'M3'))
        step = 5 * step;                    % its bound looks closer at each design (closer): 18 ms, measured
    end
    W = struct('start', 0, 'step', step, 'open', none, 'built', none + 0.02, 'sized', none + 0.2, 'measure', none, ...
        'bounds', none, 'fast', none + 0.3, 'dry', none + 0.3, 'final', none + 0.3, 'quick', 0.3);
    return
end
W = struct('start', 1.4 + 2 * any(strcmp(full, 'cost')) + 13 * numel(codes) * any(strcmp(needs, 'quiet')), ...
    'step', 0.0005, 'open', of([0.0085 0.0064 0.003 0.012 0.007]), 'built', of([0.014 0.005 0.005 0.006 0.03]), ...
    'sized', of([0.08 0.048 0.032 0.15 0.11]), 'measure', none, 'bounds', of([80 14 1.3 14 60] * 1e-5), ...
    'fast', none + 0.1, 'dry', none + 0.6, 'final', none + 0.1, 'quick', 0.1);
if any(strcmp(full, 'cost'))
    W.measure = W.measure + of([2.4 2.1 1.7 1.7 2.2]);
end
if any(strcmp(full, 'overhaul'))
    W.measure = W.measure + of([0.007 0.02 0.007 0.02 0.007]);
end
if any(strcmp(full, 'efficiency'))
    W.measure = W.measure + 0.006;
end
switch kind
    case 'app'
        [W.fast, W.quick] = deal(of([6 5.4 3.6 5.5 4.7]), 0.5);
    case 'lasts'
        [W.fast, W.final] = deal(none + 0.06, none + 0.4);
    case 'agb'
        W.fast = none + 0.3;
end
end
