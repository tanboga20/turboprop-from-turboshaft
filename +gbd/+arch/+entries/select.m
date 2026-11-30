function e = select(id, txt, src, D, group, tags, lim, sel, rows, in)
%SELECT Trace entry of the selection among the valid designs of an architecture.
%   e = gbd.arch.entries.select(id, txt, src, D, group, tags, lim, sel, rows, in)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   D, group and lim are the designs, their groups and the limits given to
%   gbd.arch.select.pick, and sel its result: a struct with best, best_N, keep and why.
%   src is the source text of the number of valid designs (the search that found them),
%   tags names the groups in the row names (a cellstr, e.g. {'N=3', 'N=4'}), rows holds
%   the output rows that describe the selected design, which the architecture words (nx3
%   cell: name, value, unit; NaN values when none is selected) and in the legacy-form
%   inputs (i_target is read).
%   Inputs: the number of valid designs, m_max, the band of the selection, the target
%   ratio, the pitch line speed limit of each stage (v_max,k of the design keys, with the
%   source the stage entries give it, gbd.arch.entries.plvSource) and, for an
%   architecture with an axis offset (a key with an offset), offset_min. Outputs:
%   n_within, the designs within m_max; n_plv and, with an offset, n_offset, the designs
%   the pitch line speed and the offset then remove (why of pick); n_keep, the designs
%   left; m_min, the lightest of them, and n_band, those within the band of it; rows;
%   m_total of the selected design; then for each group its valid designs, those within
%   m_max and m_total of its selected design (NaN without one). Checks: n_within >= 1,
%   n_keep >= 1 and, when a design is kept, m_total <= m_min + band (without one, the
%   band has no values to check).

keys = reshape([D.key], 1, []);
m = [keys.mass];
keep = sel.keep;
within = m <= lim.m_max;
m_min = min([m(keep), NaN]);
m_best = massOf(sel.best);
inputs = {
    'n_designs',  numel(D),          '–',   src
    'm_max',      lim.m_max,         'kg',  'parametre: m_max_kg'
    'Δm',         lim.select_band,   'kg',  'varsayım: rgb_inputs.select_band'
    'i_target',   in.i_target,       '–',   'iz: derived.ratio'
    };
v_max = keys(1).v_max;
for k = 1:numel(v_max)
    inputs(end + 1, :) = {sprintf('v_max,%d', k), v_max(k), 'm/s', gbd.arch.entries.plvSource()}; %#ok<AGROW>
end
out = {
    'n_within',  nnz(within),   '–'
    'n_plv',     sel.why.plv,   '–'
    };
if any(~isnan([keys.offset]))
    given = 'parametre: offset_min_mm';
    if isnan(lim.offset_min)
        given = [given ' ' gbd.ui.str('src_not_given', 'tr')];
    end
    inputs(end + 1, :) = {'offset_min', lim.offset_min, 'mm', given};
    out(end + 1, :) = {'n_offset', sel.why.offset, '–'};
end
out = [out; {
    'n_keep',    nnz(keep),                                  '–'
    'm_min',     m_min,                                      'kg'
    'n_band',    nnz(keep & m <= m_min + lim.select_band),   '–'
    }; rows; {
    'm_total',   m_best,                                     'kg'
    }];
for j = 1:numel(tags)
    out = [out; {    %#ok<AGROW>
        ['n_designs,' tags{j}],  nnz(group == j),            '–'
        ['n_within,' tags{j}],   nnz(within & group == j),   '–'
        ['m_total,' tags{j}],    massOf(sel.best_N{j}),      'kg'
        }];
end
checks = [gbd.trace.check('n_within', nnz(within), '>=', 1)
          gbd.trace.check('n_keep', nnz(keep), '>=', 1)];
if any(keep)
    checks = [checks; gbd.trace.check('m_total', m_best, '<=', m_min + lim.select_band)];
end
e = assemble(id, txt, inputs, out, checks);
end

function m = massOf(L)
% The mass of a selected design; NaN when there is none.
m = NaN;
if ~isempty(L)
    m = L.key.mass;
end
end
