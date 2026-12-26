function t = say(key, varargin)
%SAY A text of the reports of the pages in both languages: the dictionary row pagedoc_<key>.
t = gbd.calc.shared.say(['pagedoc_' key], varargin{:});
end
