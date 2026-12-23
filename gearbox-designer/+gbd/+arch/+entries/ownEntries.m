function E = ownEntries(E, S, in)
%OWNENTRIES The trace entries of a design that is not the T700 study's, in its own words.
%   E = gbd.arch.entries.ownEntries(E, S, in) takes entries E of a run on the values S
%   (gbd.params.Registry toStruct) and their legacy-form inputs in (gbd.arch.baseInputs).
%   The builders write the entries as the study needs them: they cite an input as
%   "parametre: <id>" and a general choice of the app as "varsayım: rgb_inputs.<field>", the
%   file of the T700 study it was first written for.
%   The study keeps these sources. For every other design (in has the field origin):
%     - an input that was not given is cited by what stands in for it (srcnote_own_<id>):
%       a bound, an estimate, a regulation, the design's own parts, a choice, or that the
%       value is not known;
%     - an input that another one gives (K_transient by T_transient_Nm) by that one;
%     - a general choice as "genel: <field>", which gbd.report.sourceText words with what
%       it is and why (gbd.lib.generalChoice): no value of the study stands behind it.
%     - the notes, guides and references name no requirement of the study (LD-01, A-05) and
%       none of its numbers: the overspeed is that of this engine.
%   gbd.run applies it to every entry of a run.

if ~isfield(in, 'origin')
    return
end
for k = 1:numel(E)
    if height(E(k).inputs) > 0
        E(k).inputs.source = cellfun(@(s) own(s, S), cellstr(string(E(k).inputs.source)), 'UniformOutput', false);
    end
    for lang = {'tr', 'en'}
        L = lang{1};
        E(k).(['note_' L]) = ownWords(E(k).(['note_' L]), L, in);
        E(k).(['reference_' L]) = ownReference(E(k).(['reference_' L]));
        g = E(k).(['guide_' L]);
        for f = reshape(fieldnames(g), 1, [])
            g.(f{1}) = cellfun(@(s) ownWords(s, L, in), g.(f{1}), 'UniformOutput', false);
        end
        E(k).(['guide_' L]) = g;
    end
end
end

function s = ownWords(s, lang, in)
% A text without the requirement ids and the numbers of the study.
s = regexprep(s, {' \(LD-01: (%137,5 tork|137\.5 % torque)[;,] 20 s\)', '; (LD|SYS|STR|DYN|A)-\d+\)', ...
    '\((LD|SYS|STR|DYN|A)-\d+; ', ' \(((LD|SYS|STR|DYN|A)-\d+(, )?)+\)', ...
    'Bir LD-\d+ olayı \(20 s\)', 'One LD-\d+ event \(20 s\)', ...
    ' \(önceki projede yaklaşık yarısı\)', ' \(about half in the earlier project\)'}, ...
    {'', ')', '(', '', '20 saniyelik bir aşırı tork', 'An overtorque of 20 s', '', ''});
s = strrep(s, 'rgb_inputs.rim m', [gbd.ui.fmt(in.rim, lang) ' m']);
k = gbd.ui.fmt(100 * in.overspeed, lang);
if strcmp(in.origin.overspeed, 'none')      % computed at the rated speed
    s = strrep(strrep(s, '%110 aşırı hız', 'aşırı hız'), 'the 110 % overspeed', 'the overspeed');
else
    s = strrep(strrep(s, '%110 aşırı hız', ['%' k ' aşırı hız']), '110 % overspeed', [k ' % overspeed']);
end
end

function s = ownReference(s)
% A reference without the requirements and assumptions of the study: its parts between
% '; ' (outside parentheses) that cite them are left out while another part stays.
parts = pieces(char(s));
study = contains(parts, {'gereksinimler v1', 'requirements v1', 'varsayımlar v1', 'assumptions v1'});
if ~all(study)
    s = strjoin(parts(~study), '; ');
end
end

function parts = pieces(s)
% The parts of a source or reference between '; ' outside parentheses.
depth = cumsum((s == '(') - (s == ')'));
at = [0, strfind(s, '; '), numel(s) + 1];
at = at([true, depth(at(2:end - 1)) == 0, true]);
parts = arrayfun(@(k) strtrim(s(at(k) + 1:at(k + 1) - 1)), 1:numel(at) - 1, 'UniformOutput', false);
end

function s = own(s, S)
% The source s, part by part between '; ' (outside parentheses).
parts = pieces(s);
for j = 1:numel(parts)
    parts{j} = part(parts{j}, S);
end
s = strjoin(unique(parts(~cellfun(@isempty, parts)), 'stable'), '; ');
end

function p = part(p, S)
t = regexp(p, '^parametre: (\w+)', 'tokens', 'once');
if ~isempty(t)
    p = input(p, t{1}, S);
    return
end
t = regexp(p, '^(?:varsayım|uygulamanın varsayımı): rgb_inputs\.((?:f\.)?\w+)( × m)?(.*)$', 'tokens', 'once');
if isempty(t)
    return
end
p = ['genel: ' t{1} t{2}];
if contains(t{3}, 'shaft_d0_prop')
    p = [p '; ' gbd.ui.str('srcnote_own_shaft_d0_prop', 'tr')];
end
end

function p = input(p, id, S)
% The source of the input id: as it stands while it was given.
ids = {'n_over_pct', 'n_cont_pct', 'm_accessory_kg', 'M_1P_Nm', 'mission_t', 'mission_T', 'mission_F_N', ...
    'thrust_N', 'prop_Ip_kgm2', 'K_transient', 'overhang_mm', 'span_prop_mm', 'span_stage_mm'};
if ~any(strcmp(id, ids))
    return
end
key = ['srcnote_own_' id];
switch id
    case 'M_1P_Nm'
        if strcmp(S.onep_mode, 'left_out')
            p = gbd.ui.str('srcnote_own_M_1P_left_out', 'tr');
            return
        end
        key = 'srcnote_own_M_1P_estimate';
    case {'mission_t', 'mission_T'}
        if strcmp(S.mission_mode, 'continuous')
            p = gbd.ui.str(key, 'tr');
        end
        return
    case 'mission_F_N'
        if strcmp(S.mission_mode, 'continuous')
            p = gbd.ui.str(key, 'tr');
            return
        end
    case 'K_transient'
        if ~any(isfinite(S.K_transient)) && any(isfinite(S.T_transient_Nm))
            p = 'parametre: T_transient_Nm';
            return
        end
    case 'overhang_mm'
        if ~any(isfinite(S.prop_cg_mm))
            key = 'srcnote_own_overhang_mm_no_cg';
        end
end
if ~any(isfinite(S.(id)))
    p = gbd.ui.str(key, 'tr');
    used = struct('thrust_N', 'thrust_use_N', 'prop_Ip_kgm2', 'prop_Ip_use', 'K_transient', 'K_use', ...
        'M_1P_Nm', 'M_1P_use_Nm');
    if isfield(used, id)                        % the computed value that stands in for it
        p = ['parametre: ' used.(id) '; ' p];
    end
end
end
