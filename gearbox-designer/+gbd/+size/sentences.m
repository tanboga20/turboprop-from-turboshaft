function c = sentences(sized, lang)
%SENTENCES What the sizing of the shafts did, a sentence group per shaft.
%   c = gbd.size.sentences(sized, lang): sized is what gbd.size.apply returns, lang 'tr' or 'en'.
%   c is a 1xn cell of texts: per shaft that changed its diameters before and after with the
%   conditions that made it change, per condition that still fails its value, its limit and what
%   to try next, and the mass of the design before and after.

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
        s = w('size_changed', t.name{i}, pairs{:});
        for cause = reshape(t.causes, 1, [])
            s = [s ' ' gbd.size.why(cause{1}, t.values.(cause{1}), lang)]; %#ok<AGROW>
        end
        c{end + 1} = s; %#ok<AGROW>
    end
    for cause = setdiff(reshape(t.causes, 1, []), {'torsion'})
        v = t.values.(cause{1});
        if v(2) > v(3) || strcmp(cause{1}, 'heat') && ~isnan(v(2))
            v = arrayfun(n, v, 'UniformOutput', false);
            c{end + 1} = w(['size_open_' cause{1}], t.name{i}, v{2:3 - strcmp(cause{1}, 'bearing')}); %#ok<AGROW>
        end
    end
end
v = sized.torsion;
if ~isempty(v) && v(2) > v(3)
    c{end + 1} = w('size_open_torsion', n(v(2)), n(v(3)));
end
if sized.mass_from ~= sized.mass_to
    c{end + 1} = w('size_mass', n(sized.mass_from), n(sized.mass_to));
end
end
