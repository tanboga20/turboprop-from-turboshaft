function cmd = parseCommand(text, last, expects)
%PARSECOMMAND What a line typed in the drawing workspace means.
%   cmd = gbd.sketch.parseCommand(text, last), last the last point [x y] given ([0 0] when
%   there is none), has kind, name, p, value and msg; kind is
%     'command'  name is that of a command (gbd.sketch.commands)
%     'point'    p [x y]: x,y  @dx,dy (from the last point)  r<a and @r<a (length and angle
%                [deg], from the origin and from the last point)
%     'number'   value: a single number, a length in the direction of the cursor
%     'empty'    nothing typed: the last command again
%     'error'    msg (gbd.sketch.refusal) says what is wrong
%   Decimals have a point or a comma. A comma between two numbers separates them: 12,5 is the
%   point (12, 5). With decimal commas the numbers of a point are separated by a semicolon:
%   12,5;30 is (12.5, 30).
%   cmd = gbd.sketch.parseCommand(text, last, 'number') where a tool asks for a radius, a
%   distance or an angle: 12,5 is the number 12.5 then.

if nargin < 2 || isempty(last)
    last = [0 0];
end
if nargin < 3
    expects = '';
end
cmd = struct('kind', 'error', 'name', '', 'p', [], 'value', [], 'msg', gbd.sketch.refusal());
typed = strtrim(char(text));
if isempty(typed)
    cmd.kind = 'empty';
    return
end
if isempty(regexp(typed, '^[@\d+\-.,;<]', 'once'))
    T = gbd.sketch.commands();
    word = folded(typed);
    for k = 1:size(T, 1)
        if any(strcmp(word, folded(T{k, 2})))
            cmd.kind = 'command';
            cmd.name = T{k, 1};
            return
        end
    end
    cmd.msg = gbd.sketch.refusal('command_unknown', typed);
    return
end

s = regexprep(typed, '\s|°', '');
relative = startsWith(s, '@');
s = s(1 + relative:end);
if contains(s, '<')
    v = numbers(strsplit(s, '<'));
    if numel(v) == 2 && all(isfinite(v))
        cmd.p = v(1) * [cosd(v(2)), sind(v(2))];
    end
elseif contains(s, ';')
    cmd.p = numbers(strsplit(s, ';'));
elseif contains(s, ',') && ~(strcmp(expects, 'number') && ~relative)
    parts = strsplit(s, ',');
    cmd.p = numbers(parts);
elseif ~relative
    cmd.value = numbers({s});
    if isfinite(cmd.value)
        cmd.kind = 'number';
    else
        cmd.value = [];
        cmd.msg = gbd.sketch.refusal('command_number', typed);
    end
    return
end
if numel(cmd.p) == 2 && all(isfinite(cmd.p))
    cmd.kind = 'point';
    cmd.p = cmd.p + relative * reshape(double(last), 1, 2);
else
    cmd.p = [];
    cmd.msg = gbd.sketch.refusal('command_point', typed);
end
end

function v = numbers(parts)
% The parts as numbers, NaN for one that is none; a comma is the decimal sign.
v = NaN(1, numel(parts));
parts = strrep(parts, '−', '-');              % as the page writes a number
for k = 1:numel(parts)
    if ~isempty(regexp(parts{k}, '^[+-]?(\d+([.,]\d*)?|[.,]\d+)$', 'once'))
        v(k) = str2double(strrep(parts{k}, ',', '.'));
    end
end
end

function s = folded(s)
% Small letters without marks: ÇİZGİ, çizgi and cizgi are one word.
s = regexprep(lower(regexprep(cellstr(s), {'[İIı]', '[Çç]', '[Ğğ]', '[Öö]', '[Şş]', '[Üü]'}, ...
    {'i', 'c', 'g', 'o', 's', 'u'})), '\s+', ' ');
end
