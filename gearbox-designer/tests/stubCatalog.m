function C = stubCatalog(spec)
%STUBCATALOG A catalog of stand-in architectures for the tests of the run and its views.
%   C = stubCatalog(spec) builds one catalog entry (as gbd.arch.catalog) for each element
%   of the struct array spec. Its fields, any but code left out (or empty) for its
%   default:
%     code      architecture code
%     axis      propeller axis, 'offset' (default) or 'coaxial'
%     rotation  propeller rotation, 'opposite' (default) or 'same'
%     window    [lo hi] ratio window, default [2 100]
%     mass      total mass of its one design [kg], default 50
%     hunt      hunting teeth in every mesh, default false
%     err       relative ratio error of its design, default 0
%     offset    axis offset of its design [mm], default NaN (none); a run whose
%               offset_min_mm is given gives no design when the offset is not at least
%               that (as gbd.arch.select.pick), the message "eksen kaçıklığı yetmiyor" /
%               "axis offset too small"
%     fail      '' (default: a design), 'noset' (no tooth set: the run is not ok, message
%               "takım yok" / "no tooth set"), 'error' (the run raises stub:boom) or
%               'describe' (a design, whose describe raises stub:describe)
%   Every entry carries every catalog field: paths 1, stages 1x0 (no stage, so the
%   screening writes no published stage limit), reads {} and the handles run, describe
%   and draw. Without a failure the run writes two valid trace entries with formulas
%   (teeth.rules, select) and returns one design: R.best.mass.total = mass and R.best.key
%   with mass, ratio = i_target (1 + err), ratio_err = err, hunt, v = 10, v_max = 100 and
%   offset (i_target = n_out_rpm/n_prop_rpm of S); R.groups is the one group '—',
%   designs = best, best_N = {best}, n_sets = n_designs = 1, n_pruned = 0 and in =
%   struct(). describe gives fixed texts (name "Taslak <code>", in English "Stub <code>");
%   draw draws one cylinder (Tag 'shaft', parts {'shaft'}).
%   The parameter model reads the real catalog, so a test with stand-ins keeps the
%   study's ratio (12.94, inside the window of the real M1).
%
%   Shared helper of the tests (not a test itself).

defaults = struct('axis', 'offset', 'rotation', 'opposite', 'window', [2 100], 'mass', 50, ...
    'hunt', false, 'err', 0, 'offset', NaN, 'fail', '');
noStages = reshape(struct('kind', {}, 'tooth', {}, 'search', {}, 'published', {}, ...
    'ref_tr', {}, 'ref_en', {}), 1, 0);
C = struct('code', {}, 'axis', {}, 'rotation', {}, 'paths', {}, 'stages', {}, 'window', {}, ...
    'reads', {}, 'run', {}, 'describe', {}, 'draw', {});
for k = 1:numel(spec)
    s = spec(k);
    for f = reshape(fieldnames(defaults), 1, [])
        if ~isfield(s, f{1}) || isempty(s.(f{1}))
            s.(f{1}) = defaults.(f{1});
        end
    end
    C(k) = struct('code', s.code, 'axis', s.axis, 'rotation', s.rotation, 'paths', 1, ...
        'stages', noStages, 'window', s.window, 'reads', {{}}, ...
        'run', @(S, rec, varargin) stubRun(S, rec, s), 'describe', @(L, lang) stubDescribe(L, lang, s), ...
        'draw', @(ax, L) stubDraw(ax, L));
end
C = reshape(C, 1, []);
end

function [R, ok, msg, msg_en] = stubRun(S, rec, s)
% The run of the stand-in architecture s (the architecture run of gbd.arch.catalog).
R = [];
ok = false;
msg = '';
msg_en = '';
switch s.fail
    case 'noset'
        msg = 'takım yok';
        msg_en = 'no tooth set';
        return
    case 'error'
        error('stub:boom', 'boom');
end
if isfield(S, 'offset_min_mm') && ~isnan(S.offset_min_mm) && ~(s.offset >= S.offset_min_mm)
    msg = 'eksen kaçıklığı yetmiyor';
    msg_en = 'axis offset too small';
    return
end
i_target = S.n_out_rpm / S.n_prop_rpm;
key = struct('mass', s.mass, 'ratio', i_target * (1 + s.err), 'ratio_err', s.err, ...
    'hunt', s.hunt, 'v', 10, 'v_max', 100, 'offset', s.offset);
best = struct('mass', struct('total', s.mass), 'key', key);
ref_tr = 'tests/stubCatalog.m (taslak mimari, gbd.arch.catalog gibi)';
ref_en = 'tests/stubCatalog.m (stand-in architecture, as gbd.arch.catalog)';
rec.add(gbd.trace.entry('teeth.rules', 'Taslak diş takımı', 'Stand-in tooth set', ...
    'n_{sets} = 1', ...
    gbd.trace.inTable({'i_target', i_target, '–', 'iz: derived.ratio'}), ...
    gbd.trace.outTable({'n_sets', 1, '–'}), ref_tr, ref_en, ...
    gbd.trace.check('n_sets', 1, '>=', 1), '', ''));
rec.add(gbd.trace.entry('select', 'Taslak tasarım seçimi', 'Stand-in design selection', ...
    'm_{total} = m', ...
    gbd.trace.inTable({'m', s.mass, 'kg', 'iz: teeth.rules'}), ...
    gbd.trace.outTable({'m_total', s.mass, 'kg'; 'i', key.ratio, '–'; 'h', double(s.hunt), '–'}), ...
    ref_tr, ref_en, gbd.trace.check('m_total', s.mass, '>=', 0), '', ''));
R = struct('arch', s.code, 'in', struct(), 'groups', struct('key', 1, 'label', '—'), ...
    'n_sets', 1, 'n_designs', 1, 'n_pruned', 0, 'designs', best, 'best_N', {{best}}, 'best', best);
ok = true;
end

function d = stubDescribe(L, lang, s)
% Fixed texts of a stand-in design (the describe of gbd.arch.catalog); an error for the
% stand-in s whose describe fails.
if strcmp(s.fail, 'describe')
    error('stub:describe', 'the description failed');
end
code = s.code;
if strcmp(lang, 'tr')
    [name, short] = deal(['Taslak ' code], 'taslak mimari');
else
    [name, short] = deal(['Stub ' code], 'stand-in architecture');
end
teeth = 'z = —';
modules = 'm = —';
d = struct('name', name, 'short', short, 'teeth', teeth, 'modules', modules, 'offset', NaN, ...
    'ratio', L.key.ratio, 'line', [teeth ' · ' modules]);
end

function p = stubDraw(ax, ~)
% One cylinder for a stand-in design (the draw of gbd.arch.catalog): the input label at
% its foot, the output label 15 mm below its top, the margin included as the catalog's
% draw contract says.
[X, Y, Z] = cylinder(20, 24);
h = surface(ax, X, Y, 200 * Z, 'Tag', 'shaft', 'FaceColor', [0.62 0.65 0.70], 'EdgeColor', 'none');
p = struct('parts', {{'shaft'}}, 'h', h, 'counts', struct(), 'input', [0 0 0], 'output', [0 0 185]);
end
