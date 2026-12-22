function m = meaning(prefix)
%MEANING What a check means for the part, for the report of a calculator.
%   m = gbd.calc.meaning(prefix) has the fields pass_tr, pass_en, finding_tr, finding_en,
%   next_tr and next_en: the texts <prefix>_pass, <prefix>_finding and <prefix>_next of the
%   dictionary. pass says what it means that the check holds, finding what it means that
%   it does not, next what to do then.

m = struct();
for part = {'pass', 'finding', 'next'}
    for lang = {'tr', 'en'}
        m.([part{1} '_' lang{1}]) = gbd.ui.str([prefix '_' part{1}], lang{1});
    end
end
end
