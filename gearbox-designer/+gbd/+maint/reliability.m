function R = reliability(L)
%RELIABILITY The percentages the overhaul period can be chosen for, and what they mean.
%   R = gbd.maint.reliability()
%   R = gbd.maint.reliability(L)   with the life L of a design (gbd.maint.life)
%
%   R has the fields
%     lo, hi, proposed   the ends of the range the user picks from and the value the page
%                        starts with [%], of data/maintenance/reliability.csv
%     rows               that table: what each percentage is used for, with its source
%     curve              a table over the whole percentages of the range: pct [%], factor,
%                        the period over that at 90 % for roller bearings, and period_h, the
%                        period of the design [h] (NaN without L)
%     a1                 the life factors of the bearing maker over the same range
%                        (data/bearing_a1.csv), for comparison
%     text_tr, text_en   what to know before choosing: cellstr, one paragraph each

T = gbd.maint.data('reliability');
R.lo = T.pct(T.role == "low");
R.hi = T.pct(T.role == "high");
R.proposed = T.pct(T.role == "proposed");
R.rows = T;
pct = (R.lo:R.hi).';
one = gbd.maint.life('set', 1, 'roller');
factor = gbd.maint.life('period', one, pct / 100);
period = nan(size(pct));
if nargin > 0
    period = gbd.maint.life('period', L, pct / 100);
end
R.curve = table(pct, factor, period, 'VariableNames', {'pct', 'factor', 'period_h'});
a = gbd.calc.bearing.factors().a1;
R.a1 = a(a.reliability_pct >= R.lo & a.reliability_pct <= R.hi, :);

at = @(T, x, y, p) round(T.(y)(T.(x) == p), 2);
p = [
    gbd.calc.shared.say('maint_rel_meaning')
    gbd.calc.shared.say('maint_rel_set', round(100 * 0.99^10))
    gbd.calc.shared.say('maint_rel_fall', at(R.curve, 'pct', 'factor', 95), at(R.curve, 'pct', 'factor', 99), ...
        at(R.a1, 'reliability_pct', 'a1', 95), at(R.a1, 'reliability_pct', 'a1', 99))
    gbd.calc.shared.say('maint_rel_gears')
    gbd.calc.shared.say('maint_rel_careful')
    gbd.calc.shared.say('maint_rel_choose', R.lo, R.hi, R.proposed)];
R.text_tr = p(:, 1);
R.text_en = p(:, 2);
end
