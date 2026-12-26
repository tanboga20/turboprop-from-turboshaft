function s = limitMoment(s, in)
%LIMITMOMENT The words and formulas of the limit load by the rule that applies to it.
%   s = gbd.arch.entries.limitMoment(s, in) takes a text s (or a cellstr) of a trace entry,
%   Turkish or English, that gives the limit load of the propeller with M_gyro, and gives it
%   with M_1P where that is the larger one, or with the sum of the two for a propeller above
%   2.74 m (gbd.arch.layout.limitMoment). The same for the drawn formula of the step
%   (formula_tex). Else s comes back as it is.

[~, rule] = gbd.arch.layout.limitMoment(in);
if strcmp(rule, 'gyro')
    return
end
k = 2 + strcmp(rule, 'sum');                % the column of the words below
plain = {'M_gyro', 'M_1P', 'M_gyro + M_1P'};
drawn = {'M_{gyro}', 'M_{1P}', 'M_{gyro} + M_{1P}'};
factor = {'M_gyro', 'M_1P', '(M_gyro + M_1P)'};
s = regexprep(s, '(a_p/1000 \+ |M = )M_gyro', ['$1' plain{k}]);
s = strrep(s, '1000·M_gyro', ['1000·' factor{k}]);
s = strrep(s, '{1000} + M_{gyro}', ['{1000} + ' drawn{k}]);
words = {                                   % with M_gyro, with M_1P, with the sum
    'moment jiroskopik momenttir', 'moment 1P momentidir', 'moment jiroskopik moment ile 1P momentinin toplamıdır'
    'moment de jiroskopik momenttir', 'moment de 1P momentidir', ...
        'moment de jiroskopik moment ile 1P momentinin toplamıdır'
    'the moment is the gyroscopic one', 'the moment is the 1P moment', ...
        'the moment is the sum of the gyroscopic and the 1P moment'
    'jiroskopik moment (M_gyro) eklenir', '1P momenti (M_1P) eklenir', ...
        'jiroskopik moment (M_gyro) ile 1P momenti (M_1P) eklenir'
    'The gyroscopic moment (M_gyro) is added', 'The 1P moment (M_1P) is added', ...
        'The gyroscopic moment (M_gyro) and the 1P moment (M_1P) are added'
    've jiroskopik moment eklenir', 've 1P momenti eklenir', 've jiroskopik moment ile 1P momenti eklenir'
    'the gyroscopic moment is added', 'the 1P moment is added', 'the gyroscopic and the 1P moment are added'
    '(K_tr ve M_gyro)', '(K_tr ve M_1P)', '(K_tr, M_gyro ve M_1P)'
    '(K_tr and M_gyro)', '(K_tr and M_1P)', '(K_tr, M_gyro and M_1P)'
    'Jiroskopik moment (M_gyro) yalnız limit yük kontrollerine girer.', ...
        'Jiroskopik moment (M_gyro) 1P momentinden küçüktür ve hiçbir kontrole girmez.', ...
        'Jiroskopik moment (M_gyro) yalnız limit yük kontrollerine girer.'
    'The gyroscopic moment (M_gyro) enters only the checks at limit load.', ...
        'The gyroscopic moment (M_gyro) is smaller than the 1P moment and enters no check.', ...
        'The gyroscopic moment (M_gyro) enters only the checks at limit load.'};
for j = 1:size(words, 1)
    s = strrep(s, words{j, 1}, words{j, k});
end
end
