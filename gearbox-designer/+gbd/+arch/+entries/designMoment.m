function s = designMoment(s, in, lang)
%DESIGNMOMENT The formulas of the shaft's fatigue moment with its published design moment.
%   s = gbd.arch.entries.designMoment(s, in, lang) takes the text s (or a cellstr) of a trace
%   entry with the moment of the propeller, M_1P + m_p·g·a_p/1000, and gives it as
%   gbd.arch.layout.propMoments computes it when the inputs in hold in.M_shaft: the larger of
%   that moment and M_shaft. The words that name the propeller's weight and 1P moment as the
%   load that sizes the shaft (gbd.arch.entries.mass) name M_shaft where it is the larger one.
%   The same for the drawn formula of the step (formula_tex). Without in.M_shaft s comes back
%   as it is. lang: 'tr' separates the arguments with ';'.

if ~isfield(in, 'M_shaft')
    return
end
sep = gbd.ui.byLang(lang, '; ', ', ');
own = {'m_p·g·a_p/1000 + M_1P', 'M_1P + m_p·g·a_p/1000'};
s = strrep(s, ['(' own{1} ')/2'], ['max(' own{1} sep 'M_shaft)/2']);
for k = 1:2                                 % one that already stands in a max keeps it
    s = regexprep(s, ['(?<!max\()' regexptranslate('escape', own{k})], ['max(' own{k} sep 'M_shaft)']);
end
for tex = {'M_{1P} + \frac{m_p g\,a_p}{1000}', '\frac{m_p g\,a_p}{1000} + M_{1P}'}
    s = strrep(s, tex{1}, ['\max\left(' tex{1} ',\ M_{shaft}\right)']);
end
if in.M_shaft > in.m_prop * in.g * in.prop_overhang / 1e3 + in.M_1P
    s = strrep(s, 'pervanenin 1 g ağırlığı ile 1P momentinden', 'milin tasarım eğilme momentinden (M_shaft)');
    s = strrep(s, 'the propeller''s 1 g weight and 1P moment', 'the design bending moment of the shaft (M_shaft)');
end
end
