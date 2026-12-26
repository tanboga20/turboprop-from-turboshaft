function v = verdict(A)
%VERDICT What the full check says about a design: its state in words and the answer.
%   v = gbd.audit.verdict(A) for A of gbd.audit.run, [] for a design that was not checked.
%   v has the fields
%     id        'none', 'stopped', 'fast_pass', 'fast_fail', 'final_pass' or 'final_fail'
%     tone      'na', 'warn', 'ok' or 'fail' (the badges of the app)
%     name_tr, name_en       the state in a few words: "Ön sonuç", "Hızlı kontrolden geçti",
%               "Tam denetimden geçti"
%     text_tr, text_en       what that state means, a sentence or two
%     short_tr, short_en     the same without the numbers the answer and open already give
%     answer_tr, answer_en   whether the design meets every condition
%     open_tr, open_en       how many conditions could not be evaluated and why; '' for none.
%               It is said beside every answer: what was not evaluated has not passed
%     failed    the failed rows of A, those that rule the design out first, then the one
%               farthest beyond its limit
%     judged    how many conditions were judged
%     missing   how many conditions the check should have judged and could not, as a value, a
%               calculation or a toolbox is missing; while there is one, a pass says so
%   A pass of a condition with a remedy (state 'cured') counts as met.

say = @gbd.calc.shared.say;
v = struct('id', 'none', 'tone', 'na', 'name_tr', '', 'name_en', '', 'text_tr', '', 'text_en', '', 'short_tr', '', 'short_en', '', ...
    'answer_tr', '', 'answer_en', '', 'open_tr', '', 'open_en', '', 'failed', [], 'judged', 0, 'missing', 0);
if isempty(A)
    v = put(v, 'name', say('auditpage_state_none'));
    v = put(v, 'text', say('auditpage_state_none_text'));
    v = put(v, 'answer', say('auditpage_answer_none'));
    return
end
rows = A.rows;
state = {rows.state};
cause = {rows.cause};
open = strcmp(state, 'not_evaluated');
v.judged = nnz(ismember(state, {'pass', 'cured', 'fail'}));
v.missing = nnz(open & [rows.blocking] & ismember(cause, {'error', 'data', 'absent'}));
failed = rows(strcmp(state, 'fail'));
margin = [failed.margin];
margin(isnan(margin)) = -Inf;                       % a rule that is broken comes first
[~, order] = sortrows([-double([failed.blocking]).', margin.']);
v.failed = reshape(failed(order), 1, []);
hard = nnz([failed.blocking]);

if hard > 0
    kind = 'fail';
    v.tone = 'fail';
    answer = say('auditpage_answer_fail', numel(failed));
elseif ~A.complete
    v.id = 'stopped';
    v.tone = 'warn';
    answer = say('auditpage_answer_stopped');
else
    kind = 'pass';
    v.tone = 'ok';
    answer = say('auditpage_answer_so_far', v.judged);
    if strcmp(A.tier, 'final')
        answer = say('auditpage_answer_pass', v.judged);
    end
    if ~isempty(failed)
        answer = say('auditpage_answer_light', numel(failed));
    end
end
if ~strcmp(v.id, 'stopped')
    v.id = [A.tier '_' kind];
end
name = say(['auditpage_state_' v.id]);
if hard > 0
    short = say('auditpage_state_first', {v.failed(1).name_tr, v.failed(1).name_en});
    count = say('auditpage_state_fail_count', numel(failed));
    text = {[count{1} ' ' short{1}], [count{2} ' ' short{2}]};
else
    text = say(['auditpage_state_' v.id '_text']);
    short = text;
end
v = put(v, 'short', short);
if v.missing > 0 && ~strcmp(v.id, 'stopped')
    more = say('auditpage_state_missing_text', v.missing);
    text = {[text{1} ' ' more{1}], [text{2} ' ' more{2}]};
    if hard == 0
        name = say('auditpage_state_missing', name);
        v.tone = 'warn';
    end
end
v = put(v, 'name', name);
v = put(v, 'text', text);
v = put(v, 'answer', answer);
if any(open)
    parts = say('auditpage_open', nnz(open));
    kinds = {'later', {'later', 'stopped'}; 'data', {'error', 'data', 'absent'}; 'none', {'none'}};
    for k = 1:size(kinds, 1)
        n = nnz(open & ismember(cause, kinds{k, 2}));
        if n > 0
            t = say(['auditpage_open_' kinds{k, 1}], n);
            parts = {[parts{1} ' ' t{1}], [parts{2} ' ' t{2}]};
        end
    end
    v = put(v, 'open', parts);
end
end

function v = put(v, name, t)
[v.([name '_tr']), v.([name '_en'])] = t{:};
end
