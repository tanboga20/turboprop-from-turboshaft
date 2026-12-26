function i = interval(task, ctx)
%INTERVAL When a maintenance job is due, and why.
%   i = gbd.maint.interval(task, ctx)
%
%   task   the id of a job of data/maintenance/tasks.csv, or its row (gbd.maint.data)
%   ctx    a struct, each field optional:
%     life             the life of the bearings (gbd.maint.life); [] when it is not known
%     reliability_pct  the percentage the user chose [%] (gbd.maint.reliability; the
%                      proposed one without it, and for an empty one)
%     own              the user's own intervals [h], a struct with the ids of jobs as fields;
%                      'overhaul' holds for every job that waits for the overhaul
%   i has the fields
%     value, value_hi  the interval, and the upper end of a range; NaN for none
%     unit             'h', '' without a value
%     basis            where it comes from:
%       input          the user wrote it
%       computed       the overhaul period: the time to which the chosen percentage of the
%                      boxes runs without a fatigued bearing, rounded down to 10 h, below
%                      10 h to its first digit
%       published      a published interval that holds for every gearbox
%       condition      no hours: the job is due when something happens
%       none           not calculated and not published: the maker or operator gives it
%     reason_tr, reason_en   that reason in words, never empty
%     source_tr, source_en, source_url   the document or calculation behind the value; for
%                      'condition' and 'none' that of the job
%     examples         what other engines do (rows of data/maintenance/published.csv as a
%                      struct array: id, value, value_hi, unit, text and source). They stand
%                      beside the interval and never become it.
%   Error gbd:maint:task for an id that is no job.

if ischar(task) || isstring(task)
    T = gbd.maint.data('tasks');
    id = string(task);
    task = T(T.id == id, :);
    if height(task) ~= 1
        error('gbd:maint:task', 'interval: no maintenance job ''%s''.', id);
    end
end
id = char(task.id);
rule = char(task.rule);
say = @gbd.calc.shared.say;
source = {char(task.source_tr), char(task.source_en), char(task.source_url)};
[general, examples] = published(id);
i = struct('value', NaN, 'value_hi', NaN, 'unit', '', 'basis', 'none', 'reason_tr', '', 'reason_en', '', ...
    'source_tr', '', 'source_en', '', 'source_url', '', 'examples', examples);

own = [];
if isfield(ctx, 'own') && isfield(ctx.own, id)
    own = ctx.own.(id);
end
if ~isempty(own)
    if ~(isnumeric(own) && isscalar(own) && isfinite(own) && own > 0)
        i = because(i, say('maint_own_bad'), source);
        return
    end
    [i.value, i.unit, i.basis] = deal(double(own), 'h', 'input');
    text = say('maint_own');
    if strcmp(rule, 'overhaul') && isKnown(ctx)
        pct = floor(1000 * gbd.maint.life('reliability', ctx.life, own) + 1e-6) / 10;
        text = strcat(text, {' '}, say('maint_own_chance', pct));
        R = gbd.maint.reliability();
        if pct < R.lo
            text = strcat(text, {' '}, say('maint_own_low', R.lo));
        end
    end
    i = because(i, text, [say('maint_source_own'), {''}]);
    return
end

switch rule
    case 'overhaul'
        if strcmp(id, 'overhaul')
            i = overhaul(i, ctx, source);
        else
            i = withOverhaul(i, ctx, source);
        end
    case 'published'
        [i.value, i.value_hi, i.unit, i.basis] = deal(general.value, general.value_hi, general.unit, 'published');
        i = because(i, {general.text_tr, general.text_en}, {general.source_tr, general.source_en, general.source_url});
    case 'condition'
        i.basis = 'condition';
        i = because(i, {char(task.when_tr), char(task.when_en)}, source);
    otherwise
        text = say('maint_none');
        if ~isempty(examples)
            text = strcat(text, {' '}, say('maint_none_examples'));
        end
        i = because(i, text, source);
end
end

function i = withOverhaul(i, ctx, source)
% A job that waits until the box is opened for the overhaul.
o = gbd.maint.interval('overhaul', ctx);
if isnan(o.value)
    i = because(i, strcat(gbd.calc.shared.say('maint_with_overhaul_none'), {' '}, {o.reason_tr, o.reason_en}), source);
    return
end
[i.value, i.unit, i.basis] = deal(o.value, o.unit, o.basis);
i = because(i, gbd.calc.shared.say('maint_with_overhaul', o.value), {o.source_tr, o.source_en, o.source_url});
end

function i = overhaul(i, ctx, source)
% The time to which the chosen percentage of the boxes runs without a fatigued bearing.
say = @gbd.calc.shared.say;
R = gbd.maint.reliability();
pct = R.proposed;
if isfield(ctx, 'reliability_pct') && ~isempty(ctx.reliability_pct)
    pct = ctx.reliability_pct;
end
if ~(isnumeric(pct) && isreal(pct) && isscalar(pct) && pct >= R.lo && pct <= R.hi)
    i = because(i, say('maint_overhaul_range', R.lo, R.hi), source);
    return
end
if ~isKnown(ctx)
    i = because(i, say('maint_overhaul_unknown'), source);
    return
end
t = gbd.maint.life('period', ctx.life, pct / 100);
step = min(10, 10^floor(log10(t) + 1e-12));     % 10 h, or the first digit of a shorter period
t = step * floor(t / step + 1e-9);
[i.value, i.unit, i.basis] = deal(t, 'h', 'computed');
text = strcat(say('maint_overhaul', pct, pct), {' '}, {ctx.life.note_tr, ctx.life.note_en});
i = because(i, text, [say('maint_source_life'), {'https://ntrs.nasa.gov/api/citations/20080000850/downloads/20080000850.pdf'}]);
end

function tf = isKnown(ctx)
% Whether ctx holds the life of the set of bearings.
tf = isfield(ctx, 'life') && isstruct(ctx.life) && isscalar(ctx.life) && isfield(ctx.life, 'L10_h') ...
    && isfinite(ctx.life.L10_h);
end

function i = because(i, text, source)
[i.reason_tr, i.reason_en] = text{:};
[i.source_tr, i.source_en, i.source_url] = source{:};
end

function [general, examples] = published(id)
% The published practice of a job: the interval for every gearbox, and the examples of
% other engines.
T = gbd.maint.data('published');
T = T(T.task == id, :);
S = table2struct(convertvars(removevars(T, {'task', 'read_date'}), @isstring, 'cellstr'));
general = S(strcmp({S.applies}, 'any'));
examples = reshape(rmfield(S(strcmp({S.applies}, 'other')), 'applies'), 1, []);
end
