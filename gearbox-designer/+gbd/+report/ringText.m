function s = ringText(res, lang)
%RINGTEXT What the design result says about the teeth of its ring gears.
%   s = gbd.report.ringText(res, lang) says in lang, 'tr' or 'en', for each ring gear that is
%   made with shorter teeth (gbd.calc.planetary.madeRing) by how much and why, and the pitting
%   safety factor of its mesh rated with these teeth; where that or the tooth root safety
%   factor is below its least value, what to change. A line per ring, '' for a result without
%   a design or without such a ring. The Design result page shows it on its card.

s = '';
if isempty(res) || ~isequal(res.ok, true)
    return
end
R = gbd.calc.planetary.madeRing(res);
lines = cell(1, numel(R));
for k = 1:numel(R)
    r = R(k);
    t = [text('design_ring_cut', r.cut), ' ', text('design_ring_rated', beside(r.SH, r.SH_min, lang), r.SH_min)];
    if r.SF < r.SF_min
        t = [t, ' ', text('design_ring_root', beside(r.SF, r.SF_min, lang), r.SF_min)]; %#ok<AGROW>
    end
    if r.SH < r.SH_min || r.SF < r.SF_min
        t = [t, ' ', text('design_ring_weak')]; %#ok<AGROW>
    end
    if r.several
        t = [r.(['label_' lang]) ': ' t]; %#ok<AGROW>
    end
    lines{k} = t;
end
s = strjoin(lines, newline);

    function t = text(key, varargin)
        t = gbd.calc.shared.say(key, varargin{:});
        t = t{1 + strcmp(lang, 'en')};
    end
end

function t = beside(x, limit, lang)
% x with three digits, with more where they would hide on which side of the limit it lies.
digits = 3;
t = gbd.ui.fmt(x, lang, 'Significant', digits);
while digits < 8 && x ~= limit && strcmp(t, gbd.ui.fmt(limit, lang, 'Significant', digits))
    digits = digits + 1;
    t = gbd.ui.fmt(x, lang, 'Significant', digits);
end
end
