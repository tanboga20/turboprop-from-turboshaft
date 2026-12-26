classdef LimitTableTest < matlab.unittest.TestCase
    %LIMITTABLETEST All limits of the app come from one table, data/audit/criteria.csv (gbd.audit.limit).

    methods (Test)
        function testEveryLimitSaysItsStateAndItsGround(tc)
            T = table_();
            tc.verifyTrue(all(ismember(T.state, ["" "N" "W" "L" "U"])));
            tc.verifyTrue(all(ismember(T.basis, ["" "P" "J"])));
            tc.verifyTrue(all(ismember(T.given, ["" "check"])));
            has = ~isnan(T.limit);
            tc.verifyTrue(all(T.basis(has) ~= ""), 'published or judged');
            tc.verifyTrue(all(T.source_en(has) ~= "" | T.limit_source(has) ~= ""), 'a source');
            tc.verifyTrue(all(has(T.given == "check" | T.group == "factor")), 'a number');
            % what is our own judgement says so
            own = has & T.basis == "J";
            tc.verifyTrue(all(contains(T.limit_source(own) + T.source_en(own), 'of the app')));
            published = has & T.basis == "P";
            tc.verifyFalse(any(contains(T.limit_source(published), 'choice of the app')));
            [~, first] = unique(T.id + "/" + T.state);
            tc.verifyNumElements(first, height(T), 'every condition once in a state');
        end

        function testTheFunctionGivesTheNumberOfTheTable(tc)
            T = table_();
            raw = gbd.lib.readLibrary(tablePath(), {});
            for k = reshape(find(~isnan(T.limit)), 1, [])
                id = char(T.id(k));
                if T.state(k) == ""
                    v = gbd.audit.limit(id);
                else
                    v = gbd.audit.limit(id, char(T.state(k)));
                end
                tc.verifyEqual(v, str2double(raw.limit(k)), id);       % to the last bit
            end
            tc.verifyError(@() gbd.audit.limit('pitting', 'U'), 'gbd:audit:limit');
            tc.verifyError(@() gbd.audit.limit('nothing', 'N'), 'gbd:audit:limit');
            tc.verifyError(@() gbd.audit.limit('oil_reserve'), 'gbd:audit:limit');
            % the factors are no conditions of their own on the page of the full check
            tc.verifyFalse(any(ismember({gbd.audit.criteria().id}, cellstr(T.id(T.group == "factor")))));
        end

        function testInputsStartFromTheTable(tc)
            L = @gbd.audit.limit;
            asked = {L('pitting', 'N'), L('root_endless', 'N')};
            defs = gbd.params.definitions();
            S = gbd.lib.studyCase();
            X = gbd.lib.examples();
            in = rgb_inputs();
            names = {'SH_min', 'SF_min'};
            for k = 1:2
                tc.verifyEqual(defs(strcmp({defs.id}, names{k})).default, asked{k}, names{k});
                tc.verifyEqual(S.(names{k}), asked{k}, names{k});
                tc.verifyEqual(in.(names{k}), asked{k}, names{k});
                rows = X(X.param == names{k}, :);
                tc.verifyNotEmpty(rows);
                for j = 1:height(rows)
                    tc.verifyEqual(str2double(string(rows.value(j))), asked{k}, char(rows.example(j)));
                end
            end
            % the pages: input, condition, state
            rows = {'gearpair', 'SHmin', 'pitting', 'N'; 'gearpair', 'SFmin', 'root_endless', 'N'; ...
                'planetary', 'SHmin', 'pitting', 'N'; 'planetary', 'SFmin', 'root_endless', 'N'; ...
                'special', 'SHmin', 'pitting', 'N'; 'special', 'SFmin', 'root_endless', 'N'; ...
                'housingfea', 'SH_min', 'pitting', 'N'; 'housingfea', 'SF_min', 'root_endless', 'N'; ...
                'housingfea', 'Cf', 'casting', 'L'; 'housingfea', 'Smin', 'housing_yield', 'L'; ...
                'housingfea', 'cpl_angle_mrad', 'coupling_tilt', 'N'; ...
                'gearpair', 'KHb', 'load_spread', 'N'; 'planetary', 'KHb', 'load_spread', 'N'; ...
                'carrierfea', 'KHb', 'load_spread', 'N'; 'bearing', 's0min', 'bearing_static', 'L'; ...
                'planetary', 's0min', 'bearing_static', 'L'; 'special', 's0min', 'bearing_static', 'L'; ...
                'shaft', 'nfmin', 'shaft_fatigue', 'N'; 'shaft', 'kult', 'ultimate_load', 'U'; ...
                'shaft', 'ncrmargin', 'speed_margin', 'N'; 'shaft', 'ylim_mm', 'shaft_deflection', 'N'; ...
                'shafthub', 'Smin', 'joint_yield', 'L'; 'shafthub', 'Sslip', 'joint_slip', 'L'; ...
                'bolt', 'SH', 'joint_slip', 'L'};
            for r = rows.'
                d = gbd.calc.defaults(gbd.calc.(r{1}).spec());
                tc.verifyEqual(d.(r{2}), L(r{3}, r{4}), [r{1} ' ' r{2}]);
            end
            tc.verifyEqual([in.s0_min, in.nf_min, in.ult_factor, in.ncr_margin, in.f.KHb, in.DN_max], ...
                [L('bearing_static', 'L'), L('shaft_fatigue', 'N'), L('ultimate_load', 'U'), L('speed_margin', 'N'), ...
                L('load_spread', 'N'), L('bearing_dn', 'N')]);
            tc.verifyEqual([gbd.cad.rule('liner_hold'), gbd.cad.rule('ring_pin_margin'), gbd.cad.rule('casting_factor')], ...
                [L('liner_hold', 'W'), L('ring_pins', 'L'), L('casting', 'L')]);
        end

        function testNoLimitIsTypedInTheCode(tc)
            % A number written to the name of a limit, or a strength divided by a typed factor. An exception
            % is a file, the text found in it and the reason.
            exceptions = cell(0, 3);
            found = typedLimits(repoRoot());
            for k = 1:size(found, 1)
                known = any(strcmp(exceptions(:, 1), found{k, 1}) & strcmp(exceptions(:, 2), found{k, 2}));
                tc.verifyTrue(known, sprintf('%s: %s. Take it from gbd.audit.limit', found{k, :}));
            end
        end

        function testTheSearchSeesTypedLimits(tc)
            % the search itself: what it must find, and what it must leave alone
            bad = {'in.SH_min = 1.2;', 'Cf = 1.25;', 'yield = in.shaft_sy / 1.5;', 'tau = load.sy / sqrt(3) / 1.5;', ...
                '    ''nfmin'',  ''n'',  ''–'',  ''number'', {}, 1.5,  1, 5, crit', 'x = struct(''KHb'', 1.15, ''KHa'', 1);', ...
                'a = 4 / 60 * pi / 180;', 'num(3, ''SF_min'', ''–'', ''a'', ''b'', 1.5, 1, 3)'};
            for c = bad
                tc.verifyNotEmpty(typedIn(c{1}), c{1});
            end
            good = {'% in.SH_min = 1.2;', 'in.SH_min = gbd.audit.limit(''pitting'', ''N'');', 'hfP = 1.25;', 'S_min = in.SH;', ...
                'if v.SF_min > 1', 'T = x / 1.5;'};
            for c = good
                tc.verifyEmpty(typedIn(c{1}), c{1});
            end
        end
    end
end

function T = table_()
T = gbd.lib.readLibrary(tablePath(), {'limit', 'blocking', 'own'});
for n = {'id', 'group', 'state', 'given', 'basis', 'limit_source', 'source_en'}
    T.(n{1}) = fillmissing(string(T.(n{1})), 'constant', "");
end
end

function p = tablePath()
p = fullfile(repoRoot(), 'data', 'audit', 'criteria.csv');
end

function r = repoRoot()
r = fileparts(fileparts(mfilename('fullpath')));
end

function found = typedLimits(root)
% {file, text} of every typed limit in the program.
found = cell(0, 2);
list = [dir(fullfile(root, '+gbd', '**', '*.m')); dir(fullfile(root, 'sizing', '*.m'))];
for f = reshape(list, 1, [])
    file = fullfile(f.folder, f.name);
    hits = typedIn(fileread(file, 'Encoding', 'UTF-8'));
    name = strrep(extractAfter(file, strlength(root) + 1), '\', '/');
    found = [found; [repmat({name}, numel(hits), 1), hits(:)]]; %#ok<AGROW>
end
end

function hits = typedIn(code)
% The typed limits in code, comments left out.
name = ['(?:SH_?min(?:_st)?|SF_?min(?:_st)?|nf_?min|s0_?min|ult_factor|kult|ncr_?margin|Cf|KHb|DN_?max|' ...
    'v_?max(?:_ms)?|L10_?req(?:_h)?|Sslip|S_?min|EPS_MAX|ULTIMATE|cpl_angle_mrad|ylim_mm|MAX_DIFFERENCE|' ...
    'casting_factor|ring_pin_margin|liner_hold)'];
num = '(?:\d+\.?\d*|\.\d+)(?:e\d+)?';
patterns = {['\<' name '\s*=\s*' num '\s*[;,]']                                   % a value given to it
    ['''' name ''',\s*' num '\s*[,)]']                                            % in a struct
    ['''' name ''',[^\n]*?''number'',\s*(?:\{\},\s*)?' num '\s*,']                % an input of a page
    ['num\(\d, ''' name '''[^)]*?'',\s*(?:\.\.\.\s*)?' num ',']                   % an input of a design
    '\<s[uy]\w*\s*(?:/ sqrt\(3\)\s*)?/\s*1\.\d+'                                  % a strength over a factor
    '\<shaft_s[uy]\s*(?:/ sqrt\(3\)\s*)?/\s*1\.\d+'
    'Rp02[^\n;]{0,12}/\s*1\.\d+'
    '\d{3}\s*/\s*1\.[235]\d?\>'
    '\<4\s*/\s*60\>'};                                                            % the tilt of a roller bearing
if all(cellfun(@(p) isempty(regexp(code, p, 'once')), patterns))                  % most files, and quickly
    hits = cell(1, 0);
    return
end
lines = regexprep(strsplit(code, newline), '^((?:[^%''"]|''[^'']*''|"[^"]*")*)%.*$', '$1');
code = strjoin(lines, newline);
hits = cell(1, 0);
for p = reshape(patterns, 1, [])
    hits = [hits, regexprep(regexp(code, p{1}, 'match'), '\s+', ' ')]; %#ok<AGROW>
end
end
