function [eta_pct, why] = candidate(res, c)
%CANDIDATE The efficiency of a candidate of a run, for the comparison of architectures.
%   [eta_pct, why] = gbd.calc.efficiency.candidate(res, c) for an element c of
%   res.candidates gives the efficiency of its selected design at the maximum continuous
%   power [%] (gbd.calc.efficiency.designLosses with its defaults) and why '' in both
%   languages ({tr, en}). NaN without a design, where the state of the candidate says why,
%   and for a design whose losses cannot be evaluated, with why naming the first cause.

eta_pct = NaN;
why = {'', ''};
if isempty(c.R)
    return
end
D = gbd.calc.efficiency.designLosses(struct('ok', true, 'arch', c.code, 'R', c.R, 'params', res.params));
eta_pct = 100 * D.eta;
if isnan(eta_pct) && ~isempty(D.missing)
    m = D.missing(1);
    why = gbd.calc.shared.say('efficiency_candidate_missing', {m.label_tr, m.label_en}, ...
        {m.reason_tr, m.reason_en});
elseif isnan(eta_pct)
    why = gbd.calc.shared.say('efficiency_candidate_missing', ...
        gbd.calc.shared.say('efficiency_part_design'), gbd.calc.shared.say('efficiency_reason_power'));
end
end
