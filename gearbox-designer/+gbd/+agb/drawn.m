function D = drawn(res, B)
%DRAWN The mass of an accessory gearbox as it is drawn, beside the estimate of the search.
%   D = gbd.agb.drawn(res, B) for the design res and the box B that gbd.agb.run chose. The
%   search weighs thousands of trains with the short model of gbd.agb.mass. The one that was
%   chosen is drawn part by part (gbd.cad.partPlan with the box), and the mass of these parts is
%   the mass of the box: page, steps, report, workbook and comparison all take it from here.
%   D has the fields
%     known      false when the parts could not be drawn; then the estimate stands for the mass
%     box_kg     the drawn parts of the box with its bolts, nuts and washers; the accessories are
%                no part of it
%     longer_kg  what the shaft of the reducer grows by to carry the box
%     total      box_kg + longer_kg, the mass of the box [kg]
%     estimate   the estimate of the search (B.mass.total) [kg]
%     delta      total - estimate [kg];  pct  the same in per cent of the estimate
%     both       both gearboxes together: the calculated mass of the reducer without its
%                allowance for accessory drives, and total [kg]
%     unknown    ids of bought parts whose mass is not known and not counted

m = B.mass;
D = struct('known', false, 'box_kg', NaN, 'longer_kg', NaN, 'total', m.total, 'estimate', m.total, ...
    'delta', 0, 'pct', 0, 'both', m.both, 'unknown', {{}});
res.agb = B;
try
    P = gbd.cad.partPlan(res, struct('agb', true));
catch err
    if ~startsWith(err.identifier, 'gbd:')
        rethrow(err);
    end
    return
end
x = P.layout.agb.mass;
total = x.cad_kg + x.longer_kg;
D = struct('known', true, 'box_kg', x.cad_kg, 'longer_kg', x.longer_kg, 'total', total, 'estimate', m.total, ...
    'delta', total - m.total, 'pct', 100 * (total / m.total - 1), 'both', m.both - m.total + total, ...
    'unknown', {x.unknown});
end
