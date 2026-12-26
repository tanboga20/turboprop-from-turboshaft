function key = fingerprint(id, in)
%FINGERPRINT The name under which the result of a calculation is kept.
%   key = gbd.fea.fingerprint(id, in) for the analysis id (gbd.fea.analyses) and all its
%   inputs in: 16 hexadecimal digits from the inputs and the version of the calculation
%   (gbd.fea.versions). The same gearbox gives the same key; a changed input, a changed design
%   or a changed calculation gives another one, so a result is only ever shown for the
%   gearbox it was made for.
%
%   A number counts with six digits: the last digits of a design differ from one processor to
%   the next.

text = [id newline gbd.fea.versions(id) newline written(in)];
key = gbd.fea.sha256(text);
key = key(1:16);
end

function s = written(v)
% A value as a text that is the same whenever the value is.
if isnumeric(v) || islogical(v)
    v = double(v(:).');
    v(v == 0) = 0;                                  % no negative zero
    s = sprintf('%.5e,', v);
elseif ischar(v)
    s = ['"' v '"'];
elseif isstring(v)
    v(ismissing(v)) = "";
    s = sprintf('"%s"', v);
elseif iscell(v)
    s = ['{' strjoin(cellfun(@written, reshape(v, 1, []), 'UniformOutput', false), ';') '}'];
elseif istable(v)
    names = v.Properties.VariableNames;
    s = [sprintf('table %d:', height(v)) strjoin(cellfun(@(n) [n '=' written(v.(n))], names, 'UniformOutput', false), ';')];
elseif isstruct(v)
    names = sort(fieldnames(v)).';
    s = '';
    for k = 1:numel(v)
        s = [s '(' strjoin(cellfun(@(n) [n '=' written(v(k).(n))], names, 'UniformOutput', false), ';') ')']; %#ok<AGROW>
    end
else
    error('gbd:fea:fingerprint', 'An input of the class %s has no fingerprint.', class(v));
end
end
