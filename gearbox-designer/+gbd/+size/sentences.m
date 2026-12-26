function c = sentences(sized, lang)
%SENTENCES What the sizing of the shafts did, a sentence group per shaft.
%   c = gbd.size.sentences(sized, lang): sized is what gbd.size.apply returns, lang 'tr' or 'en'.
%   c is a 1xn cell of texts: per shaft that changed its diameters before and after with the
%   conditions that made it change, per condition that still fails its value, its limit and what
%   to try next, and how much lighter or heavier the design got.

n = @(x) gbd.ui.fmt(x, lang, 'Significant', 4);
w = @(id, varargin) sprintf(gbd.ui.str(id, lang), varargin{:});
i = 1 + strcmp(lang, 'en');
c = cell(1, 0);
for t = reshape(sized.table, 1, [])
    grown = any(t.from ~= t.to);
    if grown
        pairs = {n(t.from(1)), n(t.to(1)), n(t.from(2)), n(t.to(2))};
        if i == 2
            pairs = pairs([2 1 4 3]);
        end
        id = 'size_changed';
        if t.from(1) == t.to(1)
            [id, pairs] = deal('size_changed_bore', pairs(2:4));
        elseif t.from(2) == t.to(2)
            [id, pairs] = deal('size_changed_outer', pairs(1:3));
        end
        s = w(id, t.name{i}, pairs{:});
        for cause = gbd.size.reasons(t)
            s = [s ' ' gbd.size.why(cause{1}, t.values.(cause{1}), lang)]; %#ok<AGROW>
        end
        c{end + 1} = s; %#ok<AGROW>
    end
    for cause = setdiff(reshape(t.causes, 1, []), {'torsion'})
        v = t.values.(cause{1});
        if strcmp(cause{1}, 'seat')
            if ~isnan(v(2))
                c{end + 1} = w('size_open_seat', t.name{i}, n(-v(2))); %#ok<AGROW>
            end
        elseif v(2) > v(3) || strcmp(cause{1}, 'heat') && ~isnan(v(2))
            v = arrayfun(n, v, 'UniformOutput', false);
            c{end + 1} = w(['size_open_' cause{1}], t.name{i}, v{2:3 - strcmp(cause{1}, 'bearing')}); %#ok<AGROW>
        end
    end
end
if isfield(sized, 'span') && ~isempty(sized.span)
    c{end + 1} = [w('size_span', n(sized.span(2)), n(sized.span(1))) ' ' w('size_why_span', n(sized.span(2)))];
end
if isfield(sized, 'sump') && sized.sump > 0
    c{end + 1} = [w('size_sump', n(sized.sump)) ' ' w('size_why_sump')];
end
v = sized.torsion;
if ~isempty(v) && v(2) > v(3)
    c{end + 1} = w('size_open_torsion', n(v(2)), n(v(3)));
end
if isfield(sized, 'mass_listed') && sized.mass_listed ~= sized.mass_from
    c{end + 1} = w('size_listed', n(sized.mass_from), n(sized.mass_listed));
end
more = sized.mass_to - sized.mass_from;
if more ~= 0                                % the difference: the design is weighed by its drawn parts
    id = {'size_lighter', 'size_heavier'};
    c{end + 1} = w(id{1 + (more > 0)}, gbd.ui.fmt(abs(more), lang, 'Significant', 2));
end
end
