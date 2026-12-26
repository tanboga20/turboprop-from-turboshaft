function t = lifeCeiling(res, pct)
%LIFECEILING The longest time to the first overhaul any choice of bearings gives a design.
%   t = gbd.goal.lifeCeiling(res, pct) [h] is what gbd.maint.life would give, for pct per cent
%   of the gearboxes, if every main position had the bearing with the largest load rating
%   that exists for the bore of its shaft: the largest C of the catalogue rows of its type
%   and, for rollers, of the aircraft rollers (gbd.calc.bearing.catalog, aero), whatever its
%   mass, size and speed. The planet bearings keep their own life. No bearing the bearing
%   calculator can choose lives longer, so gbd.goal.search bounds a built design with it.
%   A position for which none is strong enough counts with the life required of it, as
%   gbd.maint.life counts a position without a bearing. A position with no bearing of its bore
%   counts as one that never fails; so does the design without any (Inf).

persistent T A
if isempty(T)
    T = gbd.calc.bearing.catalog();
    A = gbd.calc.bearing.aero();
end
P = gbd.arch.parts(res);
[L, n] = deal(zeros(1, 0));
kind = cell(1, 0);
for b = P.bearings
    if b.ref.C_req == 0
        continue                            % no load reaches it
    end
    type = 'cyl_roller';
    k = 'roller';
    C = [];
    if strcmp(b.type, 'QJ')
        type = 'four_point';
        k = 'ball';
    else
        C = A.C(A.d == b.d);
    end
    C = max([C; T.C(T.type == type & T.d == b.d)]);
    if isempty(C)
        continue
    end
    L(end + 1) = b.in.L10_req * max(1, C / b.ref.C_req)^b.ref.p; %#ok<AGROW>
    kind{end + 1} = k; %#ok<AGROW>
    n(end + 1) = (1 + endsWith(b.key, '_roller')) * (1 + startsWith(b.key, 'idler')); %#ok<AGROW>
end
for s = P.planetary
    if strcmp(s.bearing, 'roller')
        L(end + 1) = s.ref.brg.L10_mission * (s.in.L10_req / gbd.arch.stage.leastL10(s.in)); %#ok<AGROW>
        if isfield(s.ref.brg, 'L_nm')       % with tilt, clearance and oil (gbd.maint.life)
            L(end) = min(L(end), s.ref.brg.L_nm);
        end
        kind{end + 1} = 'roller'; %#ok<AGROW>
        n(end + 1) = s.N; %#ok<AGROW>
    end
end
t = Inf;
if ~isempty(L)
    t = gbd.maint.life('period', gbd.maint.life('set', L, kind, n), pct / 100);
end
end
