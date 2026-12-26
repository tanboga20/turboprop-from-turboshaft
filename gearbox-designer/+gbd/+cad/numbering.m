function [P, W] = numbering(P, template, project)
%NUMBERING The part numbers and file names of a part plan, from a template.
%   [P, W] = gbd.cad.numbering(P, template, project) writes partNo and file into every
%   part of P.parts: partNo is the template with its symbols filled in, file the same in
%   ASCII (gbd.cad.asciiName). Symbols, small or capital letters, with ı or i:
%     <proje>   the project name, without spaces at its ends; 'RGB' when it is empty
%     <grup>    the part's group (part.group), two digits, or n with <grup:n>
%     <sıra>    the part's place in the plan, 1 to K over all groups, three digits, or n
%               with <sıra:n>; also written <sira>
%   A number longer than its width is written in full. The template must hold <sıra>, so
%   no two parts share a number. Without a template, or with [], it is
%   '<proje>-<grup>-<sıra>'.
%
%   W is a list of gbd.calc.warn warnings, their field 'template' or 'project':
%     cadnumbering_sequence            (error) no <sıra> in the template
%     cadnumbering_token               (error) a symbol that does not exist
%     cadnumbering_width               (error) a width that is no whole number from 1 to 6
%     cadnumbering_template_character  (error) a character Windows keeps out of file names
%     cadnumbering_project_character   (error) the same in the project name
%     cadnumbering_long                (warning) a file name of more than 60 characters
%     cadnumbering_project_empty       (info) 'RGB' stands for an empty project name
%   After an error P comes back as it was given.
%   Assumptions of the app: widths up to 6, enough for a million parts; 60 characters, so
%   that a file with the path of its folder stays below the 260 that Windows takes.
%   Error gbd:cad:numbering for a part without a group under a template that writes it.

DEFAULT = '<proje>-<grup>-<sıra>';
SYMBOLS = {'<proje>', '<grup>', '<sıra>'};
WIDTHS = [1 6];
LONGEST = 60;
FORBIDDEN = '\ / : * ? " < > |';
say = @gbd.calc.shared.say;

if nargin < 2 || isnumeric(template)
    template = DEFAULT;
end
if nargin < 3 || isempty(project)
    project = '';
end
template = char(template);
project = strtrim(char(project));
W = gbd.calc.warn();

[tokens, fixed] = regexp(template, '<[^<>]*>', 'match', 'split');
[names, widths, state] = cellfun(@readToken, tokens, 'UniformOutput', false);
unknown = strcmp(state, 'unknown');
if any(unknown)
    refuse('cadnumbering_token', 'template', ...
        {strjoin(tokens(unknown), ', '), strjoin(SYMBOLS, ', ')}, {});
end
bad = strcmp(state, 'width');
if any(bad)
    refuse('cadnumbering_width', 'template', [{strjoin(tokens(bad), ', ')}, num2cell(WIDTHS)], ...
        [num2cell(WIDTHS), {'<sıra:3>'}]);
end
if ~any(strcmp(names, 'sira'))
    refuse('cadnumbering_sequence', 'template', {}, {DEFAULT});
end
found = forbiddenIn(strjoin(fixed, ' '));
if ~isempty(found)
    refuse('cadnumbering_template_character', 'template', {found}, {FORBIDDEN});
end
found = forbiddenIn(project);
if ~isempty(found)
    refuse('cadnumbering_project_character', 'project', {found}, {FORBIDDEN});
end
if ~isempty(W)
    return
end

if isempty(project)
    project = 'RGB';
    if any(strcmp(names, 'proje'))
        W(end + 1) = gbd.calc.warn('cadnumbering_project_empty', 'project', 'info', ...
            say('cadnumbering_project_empty', project), say('cadnumbering_project_empty_action'));
    end
end
for k = 1:numel(P.parts)
    text = cell(size(tokens));
    for j = 1:numel(tokens)
        switch names{j}
            case 'proje'
                text{j} = project;
            case 'grup'
                if ~isfinite(P.parts(k).group)
                    error('gbd:cad:numbering', 'The part %s has no group.', P.parts(k).id);
                end
                text{j} = sprintf('%0*d', widths{j}, P.parts(k).group);
            case 'sira'
                text{j} = sprintf('%0*d', widths{j}, k);
        end
    end
    P.parts(k).partNo = strjoin(fixed, text);
    P.parts(k).file = gbd.cad.asciiName(P.parts(k).partNo);
end

n = max([0, cellfun(@numel, {P.parts.file})]);
if n > LONGEST
    field = 'template';
    if 2 * numel(project) * nnz(strcmp(names, 'proje')) > n        % more than half of it
        field = 'project';
    end
    W(end + 1) = gbd.calc.warn('cadnumbering_long', field, 'warning', ...
        say('cadnumbering_long', n, LONGEST), say('cadnumbering_long_action', LONGEST));
end

    function refuse(code, on, msgArgs, actionArgs)
        W(end + 1) = gbd.calc.warn(code, on, 'error', say(code, msgArgs{:}), ...
            say([code '_action'], actionArgs{:}));
    end
end

function [name, width, state] = readToken(token)
% The symbol of a token, 'proje', 'grup' or 'sira', and its width in digits; state 'ok',
% 'unknown' or 'width'.
DEFAULTS = struct('proje', NaN, 'grup', 2, 'sira', 3);
part = strtrim(strsplit(token(2:end - 1), ':', 'CollapseDelimiters', false));
name = gbd.tools.searchKey(part{1});
width = NaN;
state = 'unknown';
if ~isfield(DEFAULTS, name) || numel(part) > 1 + ~isnan(DEFAULTS.(name))
    name = '';
    return
end
width = DEFAULTS.(name);
state = 'ok';
if numel(part) > 1
    width = str2double(part{2});
    if isempty(regexp(part{2}, '^[1-6]$', 'once'))
        state = 'width';
    end
end
end

function list = forbiddenIn(text)
% The characters of text that Windows keeps out of file names, each once, '' for none; a
% control character by its code.
c = unique(regexp(text, '[\\/:*?"<>|\x00-\x1F]', 'match'), 'stable');
for k = 1:numel(c)
    if c{k} < 32
        c{k} = sprintf('U+%04X', double(c{k}));
    end
end
list = strjoin(c, ' ');
end
