function R = sizeFurther(res, opts)
%SIZEFURTHER A longer search for a lighter housing, on from one that holds.
%   R = gbd.calc.housingfea.sizeFurther(res) for a gbd.run result with what gbd.calc.housingfea.sizeDesign found in
%   res.detail. The way to hold the planets and the plates of the carriers stay. The answers of the walls are asked
%   again round the housing found, then gbd.calc.housingfea.sizeHousing tries lighter walls near it with the elements
%   of the page, also such that promise little. This takes about as long as the first search.
%   opts.progress is that of gbd.calc.housingfea.sizeDesign, with the step 4. When it gives back true, the best housing
%   so far counts, or the search ends with the error gbd:stopped before there is one.
%   Fields of R:
%     lighter  whether the housing found holds, needs no wider one for its oil (gbd.cad.oil.sumpWider) and makes the
%              design lighter; if not, the old one stays
%     Z        the housing found (gbd.calc.housingfea.sizeHousing), its t0, kg0 and g0 those of the old one
%     last     the step of the ladder with it (gbd.calc.housingfea.ladder), [] without planets that drive the propeller
%     detail   what goes into res.detail
%     kg, kg0  the mass of all the parts the app draws with it and with the old one [kg]

ABOUT = 18;                                          % solutions
say = @(step, k, share) false;
if nargin > 1 && isfield(opts, 'progress') && ~isempty(opts.progress)
    say = opts.progress;
end
massOf = @(x) gbd.cad.designMass(res, gbd.cad.partPlan(x)).drawn;
R = struct('lighter', false, 'Z', [], 'last', [], 'detail', [], 'kg', NaN, 'kg0', massOf(res));
crown = [];
if isfield(res.detail, 'crown_um')
    crown = res.detail.crown_um;
end
res.detail = rmfield(res.detail, intersect(fieldnames(res.detail), {'helix', 'crown_um'}));      % both follow from the housing
count = 0;

    function stop = tick()
        count = count + 1;
        stop = isequal(say(4, count, min(count / ABOUT, 0.97)), true);
    end

    function go()
        if tick()
            error('gbd:stopped', 'The calculation was stopped.');
        end
    end

how = struct('further', true, 'progress', @go);
if isfield(res.detail, 'coupling') && ~isempty(res.detail.coupling)
    A = sizedParts(res, res, how, @(k) tick(), crown);
    [ok, R.Z, R.last, R.detail, R.kg] = deal(A.ok, A.Z, A.last, A.detail, A.kg);
else
    R.Z = gbd.calc.housingfea.sizeHousing(res, how);
    [ok, R.detail] = deal(R.Z.ok, R.Z.detail);
    R.kg = massOf(detailed(res, R.detail));
end
R.lighter = ok && R.kg < R.kg0 - 0.005;
if R.lighter                                         % the oil runs off as it did behind the old walls
    have = 0;
    if isfield(res.detail, 'wider')
        have = res.detail.wider;
    end
    R.lighter = ~(gbd.cad.oil.sumpWider(detailed(res, R.detail)) > max(have, gbd.cad.oil.sumpWider(res)));
end
end
