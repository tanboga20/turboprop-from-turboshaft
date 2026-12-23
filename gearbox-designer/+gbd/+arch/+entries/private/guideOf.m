function g = guideOf(V, txt, base, lang)
%GUIDEOF The guide of an entry: what its builder writes with what its architecture adds.
%   g = guideOf(V, txt, base, lang) is the gbd.trace.guide in lang ('tr' or 'en') of an
%   entry whose rows V holds (gbd.trace.guideValues). base is what the builder writes, a
%   struct with the fields purpose, method, meaning, next and assumptions (cells of
%   texts in lang) and design (the items of gbd.trace.guideCalc); the field guide of the
%   texts txt (gbd.arch.entries.texts), when it has one, adds the architecture's own: its
%   purpose after the builder's, its method and design items before them (its own rows
%   come first in the tables too), its meaning, next step and assumptions after them. A
%   Turkish guide glosses its term for a spline once: "yiv (spline)" at its first use,
%   "yiv" after it, whichever text wrote it.

own = struct();
if isfield(txt, 'guide') && isstruct(txt.guide)
    own = txt.guide;
end
g = gbd.trace.guide([items(base.purpose), part(own, ['purpose_' lang])], ...
    [part(own, ['method_' lang]), items(base.method)], ...
    gbd.trace.guideCalc(V, [part(own, 'design'), base.design], lang), ...
    [items(base.meaning), part(own, ['meaning_' lang])], ...
    [items(base.next), part(own, ['next_' lang])], ...
    [items(base.assumptions), part(own, ['assumptions_' lang])]);
if strcmp(lang, 'tr')
    g = glossedOnce(g, 'yiv (spline)', 'yiv');
end
end

function g = glossedOnce(g, glossed, plain)
% The guide g with the term glossed only at its first use: every later glossed is plain.
seen = false;
for p = reshape(fieldnames(g), 1, [])
    for k = 1:numel(g.(p{1}))
        t = g.(p{1}){k};
        at = strfind(t, glossed);
        if isempty(at)
            continue
        end
        first = at(1);
        if seen
            first = 0;
        end
        for j = numel(at):-1:1
            if at(j) ~= first
                t = [t(1:at(j) - 1) plain t(at(j) + numel(glossed):end)];
            end
        end
        g.(p{1}){k} = t;
        seen = true;
    end
end
end

function c = part(own, f)
% The items of field f of own; none when it has no such field.
c = cell(1, 0);
if isfield(own, f)
    c = items(own.(f));
end
end

function c = items(x)
% A text or a cell of texts as a cell row.
if ischar(x) || isstring(x)
    c = {char(x)};
else
    c = reshape(x, 1, []);
end
end
