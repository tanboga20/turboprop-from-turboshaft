function t = words(key, varargin)
%WORDS A text of the dictionary in both languages, its numbers with three significant digits.
%   t = words(key, arg1, ...) is gbd.calc.shared.say with each number rounded first, so that a
%   sentence reads 1,54 and not 1,5439. A text argument is a char or a cell {tr, en}.

for k = 1:numel(varargin)
    if isnumeric(varargin{k})
        x = varargin{k};
        varargin{k} = {gbd.ui.fmt(x, 'tr', 'Significant', 3), gbd.ui.fmt(x, 'en', 'Significant', 3)};
    end
end
t = gbd.calc.shared.say(key, varargin{:});
end
