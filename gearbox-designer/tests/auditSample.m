function A = auditSample(kind)
%AUDITSAMPLE A full check made up for the tests of the pages, in the form of gbd.audit.run.
%   A = auditSample(kind) has a row for every condition of gbd.audit.criteria. Those the kind of
%   check reaches pass with a margin of 20 %, but
%     'pass'      the quick check without a finding
%     'fail'      the quick check in which the shafts yield (0.81, at least 1), the first in the
%                 list, and the torsional modes are too close (4 % of 10 %)
%     'final'     the detailed check without a finding
%     'missing'   the detailed check in which the housing could not be calculated
%     'stopped'   the quick check stopped after the first subject
%   The numbers are no result of the app: they never leave the tests.
%
%   Shared helper of the tests (not a test itself).

k = gbd.audit.criteria();
tier = 'fast';
if any(strcmp(kind, {'final', 'missing'}))
    tier = 'final';
end
rows = struct([]);
for c = k
    r = struct('id', c.id, 'group', c.group, 'name_tr', c.name_tr, 'name_en', c.name_en, 'blocking', c.blocking, ...
        'tier', c.tier, 'value', NaN, 'limit', c.limit, 'unit', c.unit, 'sense', c.sense, 'margin', NaN, 'distance', NaN, ...
        'much_tr', '', 'much_en', '', 'state', 'not_evaluated', 'cause', 'none', 'part_tr', '', 'part_en', '', 'check_tr', '', ...
        'check_en', '', 'reason_tr', c.why_tr, 'reason_en', c.why_en, 'tool', '', 'judged', 0, 'failed', 0, 'detail_tr', '', 'detail_en', '');
    if strcmp(c.tier, 'final') && strcmp(tier, 'fast')
        r.cause = 'later';
        [r.reason_tr, r.reason_en] = both('audit_reason_later');
    elseif ~strcmp(c.tier, 'none') && (~strcmp(kind, 'stopped') || strcmp(c.group, 'static'))
        r.limit = max(c.limit, 1);
        r.value = 1.2 * r.limit;
        if strcmp(c.sense, 'max')
            r.value = 0.8 * r.limit;
        end
        [r.margin, r.state, r.cause, r.judged, r.tool] = deal(0.2, 'pass', '', 1, 'calc.shaft');
        [r.much_tr, r.much_en] = deal('sınıra %20 var', '20 % inside the limit');
    elseif strcmp(kind, 'stopped') && ~strcmp(c.tier, 'none')
        r.cause = 'stopped';
        [r.reason_tr, r.reason_en] = both('audit_reason_stopped');
    end
    rows = [rows, r]; %#ok<AGROW>
end
if strcmp(kind, 'fail')
    rows = failing(rows, 'shaft_yield', 0.81, 1, -0.19, 'Pervane mili', 'Propeller shaft');
    rows = failing(rows, 'torsion_modes', 4, 10, -0.6, 'Bütün mil hattı', 'The whole shaft line');
elseif strcmp(kind, 'missing')
    j = strcmp({rows.id}, 'housing_yield');
    [rows(j).value, rows(j).margin, rows(j).judged] = deal(NaN, NaN, 0);
    [rows(j).state, rows(j).cause] = deal('not_evaluated', 'error');
    [rows(j).reason_tr, rows(j).reason_en] = deal('Gövde hesabı durdu.', 'The housing calculation stopped.');
end
A = struct('rows', rows);
for f = {'pass', 'cured', 'fail', 'not_evaluated', 'info'}
    A.counts.(f{1}) = nnz(strcmp({rows.state}, f{1}));
end
A.tier = tier;
A.complete = ~strcmp(kind, 'stopped');
A.ok = ~any(strcmp({rows.state}, 'fail') & [rows.blocking]);
[A.load_margin, A.load_margin_id, A.slopes, A.K, A.unused, A.seconds] = deal(1.2, 'pitting', [], [], {}, 95);
A.used = struct('id', 'calc.shaft', 'title_tr', 'Mil', 'title_en', 'Shaft', 'state', 'ran', 'seconds', 1.5, 'sets', 3);
end

function rows = failing(rows, id, value, limit, margin, tr, en)
j = strcmp({rows.id}, id);
[rows(j).value, rows(j).limit, rows(j).margin, rows(j).state, rows(j).failed] = deal(value, limit, margin, 'fail', 1);
[rows(j).part_tr, rows(j).part_en] = deal(tr, en);
rows(j).much_tr = sprintf('sınırın %%%d altında', round(-100 * margin));
rows(j).much_en = sprintf('%d %% below the limit', round(-100 * margin));
[rows(j).reason_tr, rows(j).reason_en] = deal('Değer sınırın altında kaldı.', 'The value is below the limit.');
end

function [tr, en] = both(key)
[tr, en] = deal(gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en'));
end
