function [v, parts] = mix(M, ref, weights)
%MIX The score of a design for a combined goal: weighted changes against the lightest design.
%   [v, parts] = gbd.goal.mix(M, ref, weights)
%
%   M holds the measures of the design and ref those of the lightest design (structs with one
%   number per goal: gbd.goal.measures), arrays allowed in M; weights a struct with one weight
%   per goal, 0 for one that does not count. v, less is better, is
%     v = sum of w_i c_i / sum of w_i
%   with c_i the change of measure i in percent, below 0 for a gain:
%     mass, efficiency (the power lost), size, cost    100 (x/x_ref - 1)
%     overhaul, margin (more is better)                100 (x_ref/x - 1): the change of the
%                overhauls per hour and of the load on the gears, so that a gain is worth at
%                most 100 % however long the life gets
%     quiet      2.5 per dB: 10 dB count as much as 25 % of mass, the two goals of the Army and
%                NASA for the advanced rotorcraft transmission (NASA CR-191057, summary)
%   v is 0 for the lightest design. parts has the fields id, weight (its share of the sum),
%   change (c_i) and value (their product). A measure with a weight that is missing (NaN) in M
%   or ref gives v = NaN: a score without it would compare something else.
%   gbd.goal.weights names the ready sets of weights and their sources.

ids = {'mass', 'efficiency', 'overhaul', 'size', 'cost', 'margin', 'quiet'};
w = zeros(1, numel(ids));
for k = 1:numel(ids)
    if isfield(weights, ids{k}) && ~isempty(weights.(ids{k})) && ~isnan(weights.(ids{k}))
        w(k) = weights.(ids{k});
    end
end
total = sum(w);
v = 0;
parts = struct('id', {}, 'weight', {}, 'change', {}, 'value', {});
for k = find(w > 0)
    id = ids{k};
    [x, r] = deal(NaN);
    if isfield(M, id) && isfield(ref, id)
        [x, r] = deal(M.(id), ref.(id));
    end
    switch id
        case {'overhaul', 'margin'}
            c = 100 * (r ./ x - 1);
        case 'quiet'
            c = 2.5 * (x - r);
        otherwise
            c = 100 * (x ./ r - 1);
            if strcmp(id, 'size') && r == 0      % a coaxial design has no offset to shrink
                c = zeros(size(x));
            end
    end
    v = v + w(k) / total * c;
    parts(end + 1) = struct('id', id, 'weight', w(k) / total, 'change', c, 'value', w(k) / total * c); %#ok<AGROW>
end
if total == 0
    v = NaN;
end
end
