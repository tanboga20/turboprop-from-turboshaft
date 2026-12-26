function d = dryRun(res, pct)
%DRYRUN How long a design runs after its oil is gone.
%   d = gbd.goal.dryRun(res, pct) for a design as a run result (gbd.goal.asResult) and the
%   torque after the loss, pct percent of the maximum continuous torque (NaN: the one the page
%   of the special cases proposes). It asks that page (gbd.calc.special) with the inputs the design
%   gives; it takes some seconds. d has the fields
%     known      whether this version of the app has the calculation
%     minutes    [least, middle, most]: the range of the time [min], NaN where it is not known.
%                120 stands for 120 and more, as long as the calculation follows the gearbox
%     pct        the torque it holds for [%]
%     why_tr, why_en   the part that ends the shortest run, how and at which temperature
%   d = gbd.goal.dryRun() says no more than known.
%   The time is an order of magnitude (gbd.calc.special.oilLoss). A design keeps a wish when
%   the least of the three does, as the page judges it.

d = struct('known', ~isempty(which('gbd.calc.special.compute')), 'minutes', NaN(1, 3), 'pct', NaN, ...
    'why_tr', '', 'why_en', '');
if nargin == 0 || ~d.known
    return
end
sets = gbd.calc.special.designSets(res);
if isempty(sets)
    return
end
in = gbd.calc.defaults(gbd.calc.special.spec());
for id = reshape(fieldnames(sets(1).values), 1, [])
    in.(id{1}) = sets(1).values.(id{1});
end
[in.nover_pct, in.need_min] = deal([]);
if nargin > 1 && ~isnan(pct)
    in.dry_pct = pct;
end
d.pct = in.dry_pct;
out = gbd.calc.special.compute(in);
id = {'oil_loss', 'dry_mid', 'dry_slow'};
for k = 1:3
    row = out.rows(strcmp({out.rows.id}, id{k}));
    if ~isempty(row)
        d.minutes(k) = row(1).value;
        if k == 1
            [d.why_tr, d.why_en] = deal(row(1).method_tr, row(1).method_en);
        end
    end
end
end
