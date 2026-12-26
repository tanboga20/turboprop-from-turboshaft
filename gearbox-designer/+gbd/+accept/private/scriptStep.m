function r = scriptStep(C)
%SCRIPTSTEP The MATLAB script of the design; every input it sets must be that of the design.

res = C.got.design;
file = fullfile(C.folder, 'tasarim_betigi.m');
gbd.report.writeScript(res, file);
text = fileread(file, 'Encoding', 'UTF-8');
defs = gbd.params.definitions();
wrong = {};
for d = defs(~strcmp({defs.kind}, 'derived'))
    t = regexp(text, ['(?<=\n)S\.' d.id ' = ([^;\n]*);'], 'tokens', 'once');
    v = res.params.(d.id);
    if isempty(t)
        same = false;
    elseif ischar(v) || isstring(v)
        same = strcmp(t{1}, ['''' char(v) '''']);
    else
        x = str2double(regexp(t{1}, '[^\s\[\]]+', 'match'));
        same = isequaln(double(x(:)), double(v(:)));
    end
    if ~same
        wrong{end + 1} = d.id; %#ok<AGROW>
    end
end
[~, name, ext] = fileparts(file);
r = gbd.accept.outcome(readItem([name ext], isempty(wrong), ...
    gbd.calc.shared.say('accept_script_differs', strjoin(wrong, ', '))), [], file, {file});
end
