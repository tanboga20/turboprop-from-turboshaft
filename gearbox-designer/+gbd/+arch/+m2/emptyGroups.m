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
    'Birinci kademeleri hiçbir modülle kontrollerden geçmiyor', 'Birinci kademesi hiçbir modülle kontrollerden geçmiyor', ...
        'No module lets their first stage pass its checks', 'No module lets its first stage pass its checks'
    'İkinci kademeleri hiçbir modülle kontrollerden geçmiyor', 'İkinci kademesi hiçbir modülle kontrollerden geçmiyor', ...
        'No module lets their second stage pass its checks', 'No module lets its second stage pass its checks'
    'Bu grupların her çiftinde iki kademeden biri hiçbir modülle kontrollerden geçmiyor', ...
        'Her çiftinde iki kademeden biri hiçbir modülle kontrollerden geçmiyor', ...
        'In each of their pairs one of the two stages passes its checks with no module', ...
        'In each of its pairs one of the two stages passes its checks with no module'};
what = {'birinci kademe', 'ikinci kademe', 'bir mil', 'DN sınırı', 'bir kritik devir', 'miline göre küçük kalan bir güneş'
    'the first stage', 'the second stage', 'a shaft', 'the DN limit', 'a critical speed', 'a sun too small for its shaft'};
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
        if ~one
            names = strcat('(', names, ')');
        end
        list = strjoin(names, ', ');
        list = {list, list};
        if ~one
            list = {[strjoin(names(1:end - 1), ', ') ' ve ' names{end}], [strjoin(names(1:end - 1), ', ') ...
                ' and ' names{end}]};
        end
        switch w
            case 4
                text = {'Şu grupta diş sayısı çifti yok: %s.', 'This group has no pair of tooth counts: %s.'
                    'Şu gruplarda diş sayısı çifti yok: %s.', 'These groups have no pair of tooth counts: %s.'};
            case 6
                text = {'Şu grupta sınırlar içinde tasarım yok: %s.', 'This group has no design within the limits: %s.'
                    'Şu gruplarda sınırlar içinde tasarım yok: %s.', 'These groups have no design within the limits: %s.'};
            otherwise
                if w == 5
                    k = find(kinds(r, :));
                    stop = {what{1, k(end)}, what{2, k(end)}};
                    if numel(k) > 1
                        stop = {[strjoin(what(1, k(1:end - 1)), ', ') ' ya da ' what{1, k(end)}], ...
                            [strjoin(what(2, k(1:end - 1)), ', ') ' or ' what{2, k(end)}]};
                    end
                    cause = {sprintf('Hiçbir çifti geçerli tasarım vermiyor. Onları durduran: %s', stop{1}), ...
                        sprintf('None of its pairs gives a valid design. What stops them: %s', stop{2})
                        sprintf('Çiftlerinin hiçbiri geçerli tasarım vermiyor. Onları durduran: %s', stop{1}), ...
                        sprintf('None of their pairs gives a valid design. What stops them: %s', stop{2})};
                else
                    cause = reshape(causes(w, [2 4 1 3]), 2, 2).';
                end
                text = {['Şu grupta geçerli tasarım yok: %s. ' cause{1, 1} '.'], ...
                    ['This group has no valid design: %s. ' cause{1, 2} '.']
                    ['Şu gruplarda geçerli tasarım yok: %s. ' cause{2, 1} '.'], ...
                    ['These groups have no valid design: %s. ' cause{2, 2} '.']};
        end
        tr{end + 1} = sprintf(text{2 - one, 1}, list{1}); %#ok<AGROW>
        en{end + 1} = sprintf(text{2 - one, 2}, list{2}); %#ok<AGROW>
    end
end
end
