function S = shares(srcA, srcB, opt)
%SHARES What each changed input does on its own: the run a again with one input of b at a time.
%   S = gbd.diff.shares(srcA, srcB)
%   S = gbd.diff.shares(srcA, srcB, opt)
%
%   srcA and srcB are gbd.run results, or the inputs of one (a gbd.params.Registry or a
%   struct of values, which is run first). Each input the user changed is entered alone into
%   the inputs of a, as the user would, and the design is searched again. The take-off power
%   and the maximum continuous power move together, as two ratings of one engine. opt is a
%   struct with any of the fields
%     MaxRuns   how many inputs are tried (default 8): each costs a search. 0 only lists them
%     RunFcn    what runs a design, res = f(reg): @gbd.run by default
%     Progress  stop = f(k, K, row), called before the k-th of K searches; true stops them.
%               A run under way is not interrupted
%   S has the fields
%     ok, message_tr, message_en   false with the reason when a or b gives no design
%     total       struct with mass [kg] and eta, the change from a to b
%     rows        1xK struct array, one per input: ids (cellstr), label_tr, label_en, mass and
%                 eta, the change that input makes alone (NaN when it is not known), arch, the
%                 architecture it gives, status and reason_tr, reason_en:
%                   'ok'         a design was found
%                   'no_design'  the inputs give none; the reason is the message of the run
%                   'conflict'   the value conflicts with an input of a: not run
%                   'left_out'   beyond MaxRuns: not run
%                   'cancelled'  stopped before it
%     together    struct with mass and eta: the total less the shares, what the inputs do only
%                 in company. Shares of a design with stepped sizes do not add up by themselves
%     complete    every row is 'ok': only then is together the whole of the rest
%     cancelled   the searches were stopped
%     runs        how many searches were made
%   One changed input makes the whole change and needs no search.

o = struct('MaxRuns', 8, 'RunFcn', @gbd.run, 'Progress', @(varargin) false);
if nargin > 2
    for f = reshape(fieldnames(opt), 1, [])
        o.(f{1}) = opt.(f{1});
    end
end
[a, b] = deal(resultOf(srcA, o), resultOf(srcB, o));
S = struct('ok', false, 'message_tr', '', 'message_en', '', 'total', struct('mass', NaN, 'eta', NaN), 'rows', [], ...
    'together', struct('mass', NaN, 'eta', NaN), 'complete', false, 'cancelled', false, 'runs', 0);
for r = {a, b}
    if ~r{1}.ok
        [S.message_tr, S.message_en] = deal(r{1}.message, r{1}.message_en);
        return
    end
end
S.ok = true;
base = measured(a);
S.total = less(measured(b), base);
S.rows = changedInputs(a.params, b.params);
if isscalar(S.rows)
    [S.rows.mass, S.rows.eta, S.rows.arch, S.rows.status] = deal(S.total.mass, S.total.eta, b.arch, 'ok');
    [S.together.mass, S.together.eta, S.complete] = deal(0, 0, true);
    return
end
K = min(numel(S.rows), o.MaxRuns);
for k = 1:numel(S.rows)
    r = S.rows(k);
    if k > K
        S.rows(k) = because(r, 'left_out', gbd.ui.str('diffwords_share_left_out', 'tr'), ...
            gbd.ui.str('diffwords_share_left_out', 'en'));
        continue
    end
    S.cancelled = S.cancelled || o.Progress(k, K, r);
    if S.cancelled
        S.rows(k) = because(r, 'cancelled', gbd.ui.str('diffwords_share_cancelled', 'tr'), ...
            gbd.ui.str('diffwords_share_cancelled', 'en'));
        continue
    end
    reg = registryOf(a);
    for id = r.ids
        reg.set(id{1}, b.params.(id{1}));
    end
    Q = reg.conflicts();
    if ~isempty(Q)
        S.rows(k) = because(r, 'conflict', conflictText(Q, 'tr'), conflictText(Q, 'en'));
        continue
    end
    res = o.RunFcn(reg);
    S.runs = S.runs + 1;
    if ~res.ok
        S.rows(k) = because(r, 'no_design', res.message, res.message_en);
        continue
    end
    x = less(measured(res), base);
    [r.mass, r.eta, r.arch, r.status] = deal(x.mass, x.eta, res.arch, 'ok');
    S.rows(k) = r;
end
known = strcmp({S.rows.status}, 'ok');
S.complete = all(known);
S.together = struct('mass', S.total.mass - sum([S.rows(known).mass]), 'eta', S.total.eta - sum([S.rows(known).eta]));
end

function res = resultOf(src, o)
% The result src, or the run of the inputs src.
res = src;
if ~(isstruct(src) && all(isfield(src, {'ok', 'params', 'sources', 'R'})))
    res = o.RunFcn(src);
end
end

function m = measured(res)
m = struct('mass', res.R.best.mass.total, 'eta', gbd.calc.efficiency.designLosses(res).eta);
end

function d = less(x, y)
d = struct('mass', x.mass - y.mass, 'eta', x.eta - y.eta);
end

function R = changedInputs(p, q)
% One row per changed input, the two powers of the engine as one.
R = reshape(struct('ids', {}, 'label_tr', {}, 'label_en', {}, 'mass', {}, 'eta', {}, 'arch', {}, 'status', {}, ...
    'reason_tr', {}, 'reason_en', {}), 1, 0);
powers = {'P_TO_kW', 'P_MC_kW'};
for d = gbd.params.definitions()
    if strcmp(d.kind, 'derived') || isequaln(p.(d.id), q.(d.id))
        continue
    end
    [ids, tr, en] = deal({d.id}, d.label_tr, d.label_en);
    if any(strcmp(d.id, powers))
        if any(cellfun(@(x) any(strcmp(x, d.id)), {R.ids}))
            continue                        % came with the take-off power
        end
        ids = powers(cellfun(@(id) ~isequaln(p.(id), q.(id)), powers));
        if numel(ids) > 1
            tr = gbd.ui.str('sensitivity_var_P_TO_kW', 'tr');
            en = gbd.ui.str('sensitivity_var_P_TO_kW', 'en');
        end
    end
    R(end + 1) = struct('ids', {ids}, 'label_tr', tr, 'label_en', en, 'mass', NaN, 'eta', NaN, 'arch', '', ...
        'status', '', 'reason_tr', '', 'reason_en', ''); %#ok<AGROW>
end
end

function reg = registryOf(res)
% A new registry with the inputs of the run res.
reg = gbd.params.Registry();
for d = gbd.params.definitions()
    if ~strcmp(d.kind, 'derived')
        reg.set(d.id, res.params.(d.id), res.sources.(d.id));
    end
end
end

function r = because(r, status, tr, en)
line = @(s) char(strjoin(strtrim(splitlines(string(s))), ' '));
[r.status, r.reason_tr, r.reason_en] = deal(status, line(tr), line(en));
end

function s = conflictText(Q, lang)
s = strjoin(arrayfun(@(c) gbd.ui.readableText(c.(['msg_' lang]), lang), Q, 'UniformOutput', false), ' ');
end
