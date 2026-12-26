function s = steelText(id, type, own)
%STEELTEXT What a result row says of the life factor of a bearing steel.
%   s = gbd.calc.bearing.steelText(id, type, own) for the arguments of gbd.calc.bearing.steel has
%     method   {tr, en}: how the factor of the page comes from the published one
%     source   the documents

x = gbd.calc.bearing.steel(id, type, own);
s = struct('method', {gbd.calc.shared.say('bearing_m_a_S_own')}, 'source', '');
if ~isnan(x.factor)
    s.method = gbd.calc.shared.say('bearing_m_a_S', x.factor, gbd.calc.shared.short(x.b_m), ...
        gbd.calc.shared.short(x.p), gbd.calc.shared.short(x.a));
    s.source = 'NASA TM-87014, PDF p. 10-11; ISO 281:2007, Table 1, Table 6';
end
end
