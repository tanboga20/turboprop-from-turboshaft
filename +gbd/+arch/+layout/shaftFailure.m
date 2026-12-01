function why = shaftFailure(shafts, prop, ptop, in)
%SHAFTFAILURE The first check the shafts of a design fail, with its reading; none when they pass.
%   why = gbd.arch.layout.shaftFailure(shafts, prop, ptop, in)
%
%   The validity of the shafts of a design with floating sun shafts and a propeller
%   shaft, in the order the architecture runs check them. It serves an architecture
%   whose own shafts float without a bearing in the gearbox (M2, M4): of the bearings,
%   only those of the propeller shaft are checked for DN. Own shafts on bearings, with
%   their DN rows (M0, M3), are not in it; they come with the architectures that have
%   them. shafts is a struct array of the sun shafts in their order, with the fields name
%   ('in', 'mid': the names of the readings), x (the gbd.arch.layout.quillShaft output, []
%   when the shaft finds no diameter) and top (its second output, the checks at the
%   largest diameter); prop and ptop the outputs of gbd.arch.layout.propShaft; in the
%   legacy-form inputs. why is {}
%   when the shafts pass, else {cause, reading} for gbd.arch.select.countCause:
%     shaft     the first sun shaft without a diameter, then the propeller shaft
%               (gbd.arch.layout.shaftReading of its checks at the largest diameter)
%     DN        the propeller shaft bearings above DN_max (the three bearings of the
%               shaft share its bore and speed: the reading of its QJ)
%     critical  a critical speed below its margin k_cr n, k_cr = ncr_margin n_cont_max
%               (DYN-01): the reading of every shaft, the one furthest below its margin
%               named (gbd.arch.select.reading)
%   gbd.arch.m2.run and gbd.arch.m4.run check their candidates with it.

why = {};
for s = reshape(shafts, 1, [])
    if isempty(s.x)
        why = {'shaft', gbd.arch.layout.shaftReading(s.top, s.name, in)};
        return
    end
end
if isempty(prop)
    why = {'shaft', gbd.arch.layout.shaftReading(ptop, 'prop', in)};
elseif prop.QJ.DN > in.DN_max           % the three bearings of the shaft share d and n
    why = {'DN', gbd.arch.select.reading({'DN', prop.QJ.DN, '<=', in.DN_max, 'mm·rpm'}, 'prop')};
elseif ~(all(arrayfun(@(s) s.x.ncr_ok, shafts)) && prop.ncr_ok)
    k_cr = in.ncr_margin * in.n_cont_max;
    rows = [arrayfun(@(s) {'n_crit', s.x.n_cr, '>=', k_cr * s.x.n, 'rpm'}, reshape(shafts, [], 1), ...
        'UniformOutput', false); {{'n_crit', prop.n_cr, '>=', k_cr * in.n_prop, 'rpm'}}];
    why = {'critical', gbd.arch.select.reading(vertcat(rows{:}), [{shafts.name}, {'prop'}])};
end
end
