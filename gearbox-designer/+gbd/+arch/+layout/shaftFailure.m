function why = shaftFailure(shafts, prop, ptop, in, gears)
%SHAFTFAILURE The first check the shafts of a design fail, with its reading; none when they pass.
%   why = gbd.arch.layout.shaftFailure(shafts, prop, ptop, in)
%   why = gbd.arch.layout.shaftFailure(shafts, prop, ptop, in, gears)
%
%   The validity of the own shafts of a design and of its propeller shaft, in the order
%   the architecture runs check them. An own shaft floats without a bearing in the
%   gearbox (the sun shafts of M2 and M4) or runs on two rollers and a QJ (the pinion
%   shaft of M0, the input and idler shafts of M3, a gear shaft of rgb_layout).
%   shafts is a struct array of the own shafts in their order, with the fields name
%   ('in', 'mid': the names of the
%   readings), x (the gbd.arch.layout.quillShaft or gbd.arch.layout.gearShaft output, []
%   when the shaft finds no diameter) and top (its second output, the checks at the
%   largest diameter); prop and ptop the outputs of gbd.arch.layout.propShaft or
%   gbd.arch.layout.gearPropShaft; in the sizing inputs. why is {}
%   when the shafts pass, else {cause, reading} for gbd.arch.select.countCause:
%     shaft     the first own shaft without a diameter, then the propeller shaft
%               (gbd.arch.layout.shaftReading of its checks at the largest diameter)
%     DN        a main bearing above DN_max: the bearings of each own shaft on bearings
%               (those of x with a roller; the bearings of a shaft share its bore and
%               speed: the reading of its roller), then those of the propeller shaft (the
%               reading of its QJ), the one furthest above the limit named
%               (gbd.arch.select.reading); with no own shaft on bearings, the propeller
%               shaft's alone
%     critical  a critical speed below its margin k_cr n, k_cr = ncr_margin n_cont_max
%               (sizing input ncr_margin): the reading of every shaft, the one furthest below its margin
%               named (gbd.arch.select.reading)
%     fit       a gear whose root circle lies inside its shaft (gbd.arch.layout.gearFit:
%               d_f >= d_o; a thinner rim than ISO 6336-3's bound of Y_B = 1 is an
%               integral pinion, not a failure), checked last; gears (optional, none
%               when left out) are the gears of the design as gearFit takes them, each
%               on one of these shafts by its name or on the propeller shaft ('prop')
%   gbd.arch.m0.run, gbd.arch.m2.run, gbd.arch.m3.run and gbd.arch.m4.run check their
%   candidates with it (gbd.arch.m1.run checks the gears of its designs with gearFit).

why = {};
for s = reshape(shafts, 1, [])
    if isempty(s.x)
        why = {'shaft', gbd.arch.layout.shaftReading(s.top, s.name, in)};
        return
    end
end
own = shafts(arrayfun(@(s) isfield(s.x, 'roller'), reshape(shafts, 1, [])));   % own shafts on bearings
if isempty(prop)
    why = {'shaft', gbd.arch.layout.shaftReading(ptop, 'prop', in)};
elseif ~isempty(own) && any([arrayfun(@(s) s.x.roller.DN, own), prop.QJ.DN] > in.DN_max)
    rows = [arrayfun(@(s) {'DN', s.x.roller.DN, '<=', in.DN_max, 'mm·rpm'}, reshape(own, [], 1), ...
        'UniformOutput', false); {{'DN', prop.QJ.DN, '<=', in.DN_max, 'mm·rpm'}}];
    why = {'DN', gbd.arch.select.reading(vertcat(rows{:}), [{own.name}, {'prop'}])};
elseif prop.QJ.DN > in.DN_max           % the three bearings of the shaft share d and n
    why = {'DN', gbd.arch.select.reading({'DN', prop.QJ.DN, '<=', in.DN_max, 'mm·rpm'}, 'prop')};
elseif ~(all(arrayfun(@(s) s.x.ncr_ok, shafts)) && prop.ncr_ok)
    k_cr = in.ncr_margin * in.n_cont_max;
    rows = [arrayfun(@(s) {'n_crit', s.x.n_cr, '>=', k_cr * s.x.n, 'rpm'}, reshape(shafts, [], 1), ...
        'UniformOutput', false); {{'n_crit', prop.n_cr, '>=', k_cr * in.n_prop, 'rpm'}}];
    why = {'critical', gbd.arch.select.reading(vertcat(rows{:}), [{shafts.name}, {'prop'}])};
elseif nargin > 4 && ~isempty(gears)
    d_o = struct('prop', prop.sh.d_o);
    for s = reshape(shafts, 1, [])
        d_o.(s.name) = s.x.sh.d_o;
    end
    why = gbd.arch.layout.gearFit(gears, d_o);
end
end
