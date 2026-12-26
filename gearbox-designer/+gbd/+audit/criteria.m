function k = criteria(own)
%CRITERIA The criteria of the full check of a design, each with its load case, limit and source.
%   k = gbd.audit.criteria() is a 1xN struct array, the rows of data/audit/criteria.csv in
%   their order, with the fields
%     id               name of the criterion. A condition that is asked for in two states has two rows of
%                      one name in the table; here the row of the worst gaps (W) is <id>_w
%     group            'static', 'fatigue', 'flank', 'bearing', 'oil', 'heat', 'stiffness',
%                      'speed', 'transient', 'joint', 'life', 'making', 'special' or
%                      'accessory'; their words are audit_group_<group> of the dictionary
%     name_tr, name_en   what holds when the criterion is met
%     case_tr, case_en   the load case it is judged at
%     limit            the limit [unit]; NaN when the row has no number of its own:
%                      limit_tr and limit_en then say whose limit it is
%     state            the loads and gaps it is asked for, 'N', 'W', 'L' or 'U' (gbd.audit.limit);
%                      '' where a load says nothing about it
%     basis            'P' a published precedent, 'J' the app's own judgement; '' for a value of
%                      the company or a user without a number here
%     asked            the number of the table even where limit is NaN because an input or a
%                      calculation gives the limit: the start value of that input
%     limit_source     where that number comes from, when source_en does not say it
%     limit_tr, limit_en   the limit in words
%     sense            'min' (at least the limit) or 'max' (at most)
%     unit             unit of value and limit; '–' for a pure number
%     origin           where the limit comes from (audit_origin_<origin>):
%                        rule        an airworthiness rule or a loading it prescribes
%                        published   a publication, a maker's page
%                        standard    a standard
%                        material    the material of the part
%                        input       a value the user enters for the design
%                        assumption  the app's own choice
%                        company     the company's value: without one the value is shown and
%                                    not judged
%     source_tr, source_en   the document
%     tier             'fast' (seconds), 'final' (finite elements and temperatures) or 'none':
%                      the app cannot evaluate it, and why_tr, why_en say what is missing
%     from             the checks it rests on, a cellstr of '<tool id>:<check id>'. Of several
%                      the one with the smallest margin counts. '@rated' or '@limit' behind it
%                      takes only the sets of that load (gbd.audit.run). The tool id is that of
%                      gbd.tools.catalog; 'production.dfm' has the rules of gbd.prod.dfm,
%                      'cad.parts' the findings of the part plan, 'design.agb' the checks of
%                      the accessory gearbox and 'design.audit' what the full check works out
%                      itself from the results of the calculators
%     optional         those of from that are there only in some designs or with some inputs. Any
%                      other one that its calculation does not give leaves the criterion not
%                      evaluated
%     needs            checks on the calculation itself, as the convergence of a mesh. While
%                      one of them is not passed the criterion is not evaluated
%     blocking         a design that fails it is dropped
%     own              the user can set a limit of his own (gbd.audit.limits)
%     changed          the limit is one of the user
%     why_tr, why_en   for tier 'none' why it is not evaluated; '' otherwise
%   Rows of the group 'factor' are left out: they hold limits inside other conditions, for
%   gbd.audit.limit alone.
%   A tool or check of from that the app does not have yet leaves the criterion not evaluated.
%
%   k = gbd.audit.criteria(own) with own of gbd.audit.limits puts the user's limits in the
%   place of those of the table; their origin is then 'company'.

persistent kept
if isempty(kept)
    kept = readRows();
end
k = kept;
if nargin < 1 || isempty(own)
    return
end
for id = reshape(fieldnames(own), 1, [])
    j = find(strcmp({k.id}, id{1}) & [k.own], 1);
    if isempty(j)
        continue
    end
    e = own.(id{1});
    source = {e.source, e.source};
    if isempty(strtrim(e.source))
        source = gbd.calc.shared.say('audit_own_source');
    end
    [k(j).limit, k(j).origin, k(j).changed] = deal(e.value, 'company', true);
    [k(j).source_tr, k(j).source_en] = source{:};
    words = gbd.calc.shared.say('audit_own_limit');
    [k(j).limit_tr, k(j).limit_en] = words{:};
end
end

function k = readRows()
% The table as the struct array of the help.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'audit', 'criteria.csv');
T = gbd.lib.readLibrary(file, {'limit', 'blocking', 'own'});
T = T(T.group ~= "factor", :);
texts = T.Properties.VariableNames(varfun(@isstring, T, 'OutputFormat', 'uniform'));
for name = texts
    T.(name{1}) = cellstr(fillmissing(T.(name{1}), 'constant', ""));
end
T.blocking = T.blocking == 1;
T.own = T.own == 1;
T.changed = false(height(T), 1);
T.asked = T.limit;
T.limit(strcmp(T.given, 'check')) = NaN;          % the check brings the limit of its input
T.from = cellfun(@listOf, T.from, 'UniformOutput', false);
T.needs = cellfun(@listOf, T.needs, 'UniformOutput', false);
T.optional = cellfun(@listOf, T.optional, 'UniformOutput', false);
order = {'id', 'group', 'name_tr', 'name_en', 'case_tr', 'case_en', 'limit', 'limit_tr', 'limit_en', 'sense', ...
    'unit', 'origin', 'source_tr', 'source_en', 'tier', 'from', 'optional', 'needs', 'blocking', 'own', 'changed', 'why_tr', 'why_en', ...
    'state', 'basis', 'asked', 'limit_source'};
worst = strcmp(T.state, 'W') & cellfun(@(id) nnz(strcmp(T.id, id)) > 1, T.id);
T.id(worst) = strcat(T.id(worst), '_w');
k = reshape(table2struct(T(:, order)), 1, []);
end

function c = listOf(s)
c = reshape(strtrim(strsplit(s, ',')), 1, []);
c = c(~cellfun(@isempty, c));
end
