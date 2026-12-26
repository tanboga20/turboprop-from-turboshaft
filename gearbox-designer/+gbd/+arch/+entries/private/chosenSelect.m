function e = chosenSelect(id, txt, src, D, group, tags, lim, sel, rows, in)
%CHOSENSELECT Trace entry of the selection when the run describes a chosen design.
%   e = chosenSelect(id, txt, src, D, group, tags, lim, sel, rows, in): the entry of select.m here
%   for a run that did not search but built the design of a choice (in.stage, in.goal:
%   gbd.arch.readChoice). D is that design, src, group, tags, lim, sel, rows and txt as gbd.arch.entries.select
%   takes them. The rows that describe the design and the limits it must keep, the pitch
%   line speeds and the smallest axis offset, are those of the ordinary entry; the
%   lightest design is left out, as nothing was compared here. The texts say what the
%   design was chosen for and where the search was made (data/strings/goal.csv, goal_select_*);
%   of what the architecture adds (txt.guide) the relations of the design are kept, not what
%   it says about its search.
%   The lightest design over every module and width (in.variants, gbd.arch.select.staged) is
%   told in the same form: D then holds the designs the search built, the entry gives the
%   lightest of each group too and what the weighing of the lightest ones said (n_w,
%   m_drawn,min, as select.m does), and its texts are those of data/strings/width.csv.

wide = isfield(in, 'variants');
own = struct();
if isfield(txt.guide, 'design')
    own.design = txt.guide.design;
end
ranked = isfield(txt.guide, 'ranked') && txt.guide.ranked;
W = weighed(sel);
txt.guide = own;
key = D(1).key;
if wide
    key = sel.best.key;
else
    src = gbd.ui.str('label_chosen', 'tr');
end
inputs = {
    'n_designs',  numel(D),      '–',   src
    'i_target',   in.i_target,   '–',   'iz: derived.ratio'
    };
for k = 1:numel(key.v_max)
    inputs(end + 1, :) = {sprintf('v_max,%d', k), key.v_max(k), 'm/s', gbd.arch.entries.plvSource()}; %#ok<AGROW>
end
out = {'n_plv', sel.why.plv, '–'};
keep = {'n_keep', 'n_designs − n_plv', @(v) v('n_designs') - v('n_plv')};
if ~isnan(key.offset)
    given = 'parametre: offset_min_mm';
    if isnan(lim.offset_min)
        given = [given ' ' gbd.ui.str('src_not_given', 'tr')];
    end
    inputs(end + 1, :) = {'offset_min', lim.offset_min, 'mm', given};
    out(end + 1, :) = {'n_offset', sel.why.offset, '–'};
    keep = {'n_keep', 'n_designs − n_plv − n_offset', @(v) v('n_designs') - v('n_plv') - v('n_offset')};
end
out = [out; {'n_keep', nnz(sel.keep), '–'}; rows; {'m_total', key.mass, 'kg'}];
checks = gbd.trace.check('n_keep', nnz(sel.keep), '>=', 1);
if wide && W.n > 0
    least = leastDrawn(D, W);
    out = [out; {'n_w', W.n, '–'; 'm_drawn,min', least, 'kg'; 'm_drawn', drawnOf(sel.best), 'kg'}];
    checks = [checks; gbd.trace.check('m_drawn', drawnOf(sel.best), '<=', least)];
elseif isfinite(drawnOf(sel.best))
    out(end + 1, :) = {'m_drawn', drawnOf(sel.best), 'kg'};
end
for j = 1:numel(tags) * wide
    m = NaN;
    if ~isempty(sel.best_N{j})
        m = sel.best_N{j}.key.mass;
    end
    out = [out; {['n_designs,' tags{j}], nnz(group == j), '–'; ['m_total,' tags{j}], m, 'kg'}]; %#ok<AGROW>
    if W.n > 0
        out(end + 1, :) = {['m_drawn,' tags{j}], drawnOf(sel.best_N{j}), 'kg'}; %#ok<AGROW>
    end
end
V = gbd.trace.guideValues(inputs, out);
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    say = @(row) gbd.ui.str(['goal_select_' row], lang);
    if wide
        purpose = sprintf(gbd.ui.str('width_select_purpose', lang), gbd.ui.fmt(in.variants, lang));
    elseif isempty(in.goal)
        purpose = say('purpose_own');
    else
        purpose = sprintf(say('purpose'), gbd.ui.str(['goal_' in.goal], lang));
    end
    w = gbd.arch.stage.widths();
    base = struct('purpose', purpose, 'method', {{say('method')}}, ...
        'design', {{{gbd.ui.str('goal_select_design', 'tr'), gbd.ui.str('goal_select_design', 'en'), keep}}}, ...
        'meaning', {[gbd.trace.guideChecks(checks, lang, {'n_keep'}, 'Units', V), {say('meaning')}]}, ...
        'next', {{say('next')}}, 'assumptions', {{sprintf(say('assumptions'), gbd.ui.fmt(w(1), lang), ...
        gbd.ui.fmt(w(end), lang))}});
    if wide
        say = @(row) gbd.ui.str(['width_select_' row], lang);
        base.method = [{sprintf(say('method'), gbd.ui.fmt(numel(D), lang))}, base.method];
        order = '';
        if W.n > 0
            order = [' ' weighing(W, sel.best, lang)];
        end
        base.meaning{end} = [lightest(W, gbd.arch.massOf(sel.best), lang) order ' ' say('meaning')];
        if ranked
            base.next = {say('next')};
        end
        base.assumptions = {sprintf(say('assumptions'), gbd.ui.fmt(w(1), lang), gbd.ui.fmt(w(end), lang), ...
            gbd.ui.fmt(w(2) - w(1), lang))};
    end
    G{k} = guideOf(V, txt, base, lang);
end
rowsOf = 'goal_select_';
if wide
    rowsOf = 'width_select_';
end
[txt.title_tr, txt.title_en] = deal(gbd.ui.str([rowsOf 'title'], 'tr'), gbd.ui.str([rowsOf 'title'], 'en'));
[txt.note_tr, txt.note_en] = deal(gbd.ui.str([rowsOf 'note'], 'tr'), gbd.ui.str([rowsOf 'note'], 'en'));
txt.formula_tex = 'v_j \le v_{max,j},\quad m_{total} = m(z,\, m_n,\, \psi,\, K_{H\beta})';
if wide && W.n > 0
    txt.formula_tex = [txt.formula_tex ',\quad k^{*} = \arg\min_{k \in W} m_{drawn,k}'];
end
e = assemble(id, txt, inputs, out, checks, G{:});
end
