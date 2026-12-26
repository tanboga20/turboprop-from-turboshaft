function t = say(key, varargin)
%SAY A text of the dictionary in both languages, its numbers in each language's format.
%   t = gbd.calc.shared.say(key, arg1, arg2, ...) is the 1x2 cellstr {tr, en}:
%   sprintf of the dictionary text key (gbd.ui.str) of each language with the arguments.
%   A number argument enters its %s as gbd.ui.fmt writes it in that language (1.703,5 /
%   1,703.5), a 1x2 cellstr argument with the text of that language, and a char as it is.
%   Without arguments nothing is filled, so a percent sign may stand alone or doubled (%%):
%   sprintf would drop the text after a lone one.

langs = {'tr', 'en'};
t = cell(1, 2);
if isempty(varargin)
    for j = 1:2
        t{j} = strrep(gbd.ui.str(key, langs{j}), '%%', '%');
    end
    return
end
for j = 1:2
    args = cell(size(varargin));
    for k = 1:numel(varargin)
        a = varargin{k};
        if isnumeric(a) || islogical(a)
            args{k} = gbd.ui.fmt(double(a), langs{j});
        elseif iscell(a)
            args{k} = a{j};
        else
            args{k} = char(a);
        end
    end
    t{j} = sprintf(gbd.ui.str(key, langs{j}), args{:});
end
end
