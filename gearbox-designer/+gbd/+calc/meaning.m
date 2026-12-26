function m = meaning(prefix, varargin)
%MEANING What a check means for the part, for the report of a calculator.
%   m = gbd.calc.meaning(prefix) has the fields pass_tr, pass_en, finding_tr, finding_en,
%   next_tr and next_en: the texts <prefix>_pass, <prefix>_finding and <prefix>_next of the
%   dictionary. pass says what it means that the check holds, finding what it means that
%   it does not, next what to do then.
%   m = gbd.calc.meaning(prefix, value, ...) fills the places %s of pass and finding with the
%   values (gbd.calc.shared.say).

m = struct();
for part = {'pass', 'finding', 'next'}
    key = [prefix '_' part{1}];
    t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
    if ~isempty(varargin) && ~strcmp(part{1}, 'next')
        t = gbd.calc.shared.say(key, varargin{:});
    end
    [m.([part{1} '_tr']), m.([part{1} '_en'])] = t{:};
end
end
