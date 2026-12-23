function e = chosenSelect(id, txt, D, lim, sel, rows, in)
%CHOSENSELECT Trace entry of the selection when the run describes a chosen design.
%   e = chosenSelect(id, txt, D, lim, sel, rows, in): the entry of gbd.arch.entries.select
%   for a run that did not search but built the design of a choice (in.stage, in.goal:
%   gbd.arch.readChoice). D is that design, lim, sel, rows and txt as gbd.arch.entries.select
%   takes them. The rows that describe the design and the limits it must keep, the pitch
%   line speeds and the smallest axis offset, are those of the ordinary entry; the band and
%   the lightest design are left out, as nothing was compared here. The texts say what the
%   design was chosen for and where the search was made (data/strings/goal.csv, goal_select_*);
%   of what the architecture adds (txt.guide) the relations of the design are kept, not what
%   it says about its search.

own = struct();
if isfield(txt.guide, 'design')
    own.design = txt.guide.design;
end
txt.guide = own;
key = D(1).key;
inputs = {
    'n_designs',  1,             '–',   gbd.ui.str('label_chosen', 'tr')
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
V = gbd.trace.guideValues(inputs, out);
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    say = @(row) gbd.ui.str(['goal_select_' row], lang);
    if isempty(in.goal)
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
    G{k} = guideOf(V, txt, base, lang);
end
[txt.title_tr, txt.title_en] = deal(gbd.ui.str('goal_select_title', 'tr'), gbd.ui.str('goal_select_title', 'en'));
[txt.note_tr, txt.note_en] = deal(gbd.ui.str('goal_select_note', 'tr'), gbd.ui.str('goal_select_note', 'en'));
txt.formula_tex = 'v_j \le v_{max,j},\quad m_{total} = m(z,\, m_n,\, \psi,\, K_{H\beta})';
e = assemble(id, txt, inputs, out, checks, G{:});
end
