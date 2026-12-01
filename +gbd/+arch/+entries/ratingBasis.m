function s = ratingBasis(lang)
%RATINGBASIS The sentence of the notes on the basis of the load ratings of the planet bearing.
%   s = gbd.arch.entries.ratingBasis(lang) is the sentence, in lang 'tr' or 'en', that
%   the notes of layout.bearings of every architecture with a planet bearing give its
%   load ratings C and C_0 (legacy planet_bearing, planet_bearing.m:28-32): C and C_0
%   follow ISO 281 and ISO 76; b_m = 1.1 agrees with ISO 281:2007 Table 6; f_c = 88
%   agrees with ISO/TR 1281-1:2021 and lies below the value of ISO 281:2007 Table 7 at
%   the gamma of the bearing's ratios (0.160), but that table asks for the roller length
%   less its chamfers, which uses up the room; the C_0 relation has not been checked
%   against the text of ISO 76:2006. Numbers only from the standards, cited by document
%   and place.

if strcmp(lang, 'tr')
    s = ['C ve C_0 ISO 281 ve ISO 76''yı izler; b_m = 1,1 ISO 281:2007 Tablo 6 ile aynıdır; f_c = 88, ' ...
        'ISO/TR 1281-1:2021 ile uyumludur ve ISO 281:2007 Tablo 7''nin γ = 0,160''taki 88,5 değerinin ' ...
        'altındadır; Tablo 7 ise pahları düşülmüş makara boyunu ister ve bu, aradaki payı tüketir; C_0 ' ...
        'bağıntısı ISO 76:2006 metniyle denetlenmedi (planet_bearing.m:28-32).'];
else
    s = ['C and C_0 follow ISO 281 and ISO 76; b_m = 1.1 agrees with ISO 281:2007 Table 6; f_c = 88 ' ...
        'agrees with ISO/TR 1281-1:2021 and lies below the 88.5 of ISO 281:2007 Table 7 at γ = 0.160, ' ...
        'but Table 7 asks for the roller length less its chamfers, which uses up that room; the C_0 ' ...
        'relation has not been checked against the text of ISO 76:2006 (planet_bearing.m:28-32).'];
end
end
