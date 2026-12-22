function [tr, en] = emptyGroups(labels, selected, designs, pairs, stops)
%EMPTYGROUPS The groups of planet counts of M2 without a selected design, and why, as its guide reads them.
%   [tr, en] = gbd.arch.m2.emptyGroups(labels, selected, designs, pairs, stops)
%
%   The meaning items of the select step of M2 (gbd.arch.m2.run) on its groups of planet
%   counts (N1, N2) without a selected design: cell rows in Turkish (tr) and English (en),
%   empty when every group has one. For each group g, labels{g} names it as the guide
%   reads it ('N,1 = 5, N,2 = 3'), selected(g) says whether it has a selected design,
%   designs(g) counts its valid designs evaluated, pairs(g) its pairs of tooth sets, and
%   the row stops(g, :) says what stops its pairs as the search records it, each pair at
%   its first failing step: the
%   first stage (no module passes it), the second stage (the first passing), a shaft
%   without a diameter, the DN limit, a critical speed and a sun's fit on its shaft (in
%   this order; a row of five has no fit). A group
%   without a selected design is read as one
%     - without a pair of tooth sets (pairs 0);
%     - without a design within the limits: it has a valid design (the search prunes no
%       pair of a group without a design within them: gbd.arch.select.prunedSearch);
%     - whose pairs stages alone stop: its first stage in every pair, its second, or one
%       stage or the other in each pair;
%     - whose pairs a shaft, the DN limit, a critical speed or a sun's fit stops, some of
%       them at least: none of its pairs gives a valid design, and the parentheses name
%       what stops them, of the six above those the search recorded.
%   Groups read the same way share one item, named in their order.

tr = cell(1, 0);
en = cell(1, 0);
G = numel(labels);
stops(:, end + 1:6) = false;                % a row of five: no fit recorded
why = zeros(1, G);
for g = find(~reshape(selected, 1, []))
    x = stops(g, :);
    if pairs(g) == 0
        why(g) = 4;
    elseif designs(g) > 0
        why(g) = 6;
    elseif any(x(3:6))
        why(g) = 5;
    elseif x(1) && x(2)
        why(g) = 3;
    elseif x(2)
        why(g) = 2;
    elseif x(1)
        why(g) = 1;
    else
        why(g) = 6;                         % nothing recorded: read as no design within the limits
    end
end
causes = {
    'birinci kademeleri hiçbir modülle geçmiyor', 'birinci kademesi hiçbir modülle geçmiyor', ...
        'their first stage passes with no module', 'its first stage passes with no module'
    'ikinci kademeleri hiçbir modülle geçmiyor', 'ikinci kademesi hiçbir modülle geçmiyor', ...
        'their second stage passes with no module', 'its second stage passes with no module'
    'çiftlerinin her birinde kademelerden biri hiçbir modülle geçmiyor', ...
        'her çiftinde kademelerden biri hiçbir modülle geçmiyor', ...
        'in each of their pairs one stage passes with no module', 'in each of its pairs one stage passes with no module'};
what = {'birinci kademe', 'ikinci kademe', 'bir mil', 'DN sınırı', 'bir kritik hız', 'bir güneşin miline oturması'
    'the first stage', 'the second stage', 'a shaft', 'the DN limit', 'a critical speed', 'a sun''s fit on its shaft'};
for w = 1:6
    in = find(why == w);
    if isempty(in)
        continue
    end
    kinds = true(1, 0);                     % one item for the cause, or one for each set of stops
    if w == 5
        kinds = unique(stops(in, :), 'rows', 'stable');
    end
    for r = 1:max(1, size(kinds, 1))
        g = in;
        if w == 5
            g = in(ismember(stops(in, :), kinds(r, :), 'rows'));
        end
        one = isscalar(g);
        names = labels(g);
        list = strjoin(names, '; ');
        list = {list, list};
        if ~one
            list = {[strjoin(names(1:end - 1), '; ') ' ve ' names{end}], [strjoin(names(1:end - 1), '; ') ...
                ' and ' names{end}]};
        end
        switch w
            case 4
                text = {'%s grubunda takım çifti yok.', 'The group %s has no pair of tooth sets.'
                    '%s gruplarında takım çifti yok.', 'The groups %s have no pair of tooth sets.'};
            case 6
                text = {'%s grubunda sınırlar içinde tasarım yok.', 'The group %s has no design within the limits.'
                    '%s gruplarında sınırlar içinde tasarım yok.', 'The groups %s have no design within the limits.'};
            otherwise
                if w == 5
                    k = find(kinds(r, :));
                    stop = {what{1, k(end)}, what{2, k(end)}};
                    if numel(k) > 1
                        stop = {[strjoin(what(1, k(1:end - 1)), ', ') ' ya da ' what{1, k(end)}], ...
                            [strjoin(what(2, k(1:end - 1)), ', ') ' or ' what{2, k(end)}]};
                    end
                    cause = {sprintf('hiçbir çifti geçerli tasarım vermiyor (onları durduran: %s)', stop{1}), ...
                        sprintf('none of its pairs gives a valid design (what stops them: %s)', stop{2})
                        sprintf('çiftlerinin hiçbiri geçerli tasarım vermiyor (onları durduran: %s)', stop{1}), ...
                        sprintf('none of their pairs gives a valid design (what stops them: %s)', stop{2})};
                else
                    cause = reshape(causes(w, [2 4 1 3]), 2, 2).';
                end
                text = {['%s grubunda geçerli tasarım yok: ' cause{1, 1} '.'], ...
                    ['The group %s has no valid design: ' cause{1, 2} '.']
                    ['%s gruplarında geçerli tasarım yok: ' cause{2, 1} '.'], ...
                    ['The groups %s have no valid design: ' cause{2, 2} '.']};
        end
        tr{end + 1} = sprintf(text{2 - one, 1}, list{1}); %#ok<AGROW>
        en{end + 1} = sprintf(text{2 - one, 2}, list{2}); %#ok<AGROW>
    end
end
end
