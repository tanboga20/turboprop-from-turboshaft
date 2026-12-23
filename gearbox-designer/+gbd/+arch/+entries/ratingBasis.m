function s = ratingBasis(lang, cw)
%RATINGBASIS The sentences of the notes on the basis of the load ratings of the planet bearing.
%   s = gbd.arch.entries.ratingBasis(lang, cw) are the sentences, in lang 'tr' or 'en', that
%   the notes of layout.bearings of every architecture with a planet bearing give its load
%   ratings C and C_0 (legacy planet_bearing, planet_bearing.m:28-32). cw is the ratio of
%   the roller diameter to the bore, D_w/D_or (rgb_inputs.brg_Dw_ratio), which fixes the
%   ratio γ = D_w/D_pw = cw/(1 − cw) of every planet bearing, as D_pw = D_or − D_w. They
%   say: C and C_0 follow ISO 281 and ISO 76; b_m = 1.1 agrees with ISO 281:2007
%   Table 6; f_c = 88 agrees with ISO/TR 1281-1:2021 and, at γ = 0.160 (cw = 0.138), lies
%   below the value of ISO 281:2007 Table 7, but the rating uses the effective roller
%   length L_we, less its chamfers, which uses up that room (at another γ neither document
%   has been compared, and the sentences say so); C_0 is formula (12) of ISO 76:2006; for
%   rollers longer than 2.5 D_w ISO 281:2007, 7.1.1, asks for a smaller C, which the life of
%   ISO 16281 covers by its slices. Numbers only from the standards, cited by document
%   and place.

gamma = cw / (1 - cw);
g = gbd.ui.fmt(gamma, lang, 'Decimals', 3);
if strcmp(lang, 'tr')
    s = ['Yük sayıları (C ve C_0) ISO 281 ve ISO 76 standartlarını izler. Bağıntıdaki b_m = 1,1 standarttaki değerle ' ...
        'aynıdır (ISO 281:2007, Tablo 6). '];
    if abs(gamma - 0.160) < 5e-4
        s = [s 'Geometri katsayısı f_c = 88 alınır. Bu değer ISO/TR 1281-1:2021 ile uyumludur. ISO 281 bu makara oranı için biraz daha büyük bir ' ...
            'değer verir: 88,5 (Tablo 7, γ = D_w/D_pw = ' g '). Buna karşılık C, makaranın pahları düşülmüş boyuyla ' ...
            '(L_we) hesaplanır. Bu da aradaki farkı kapatır.'];
    else
        s = [s 'Geometri katsayısı f_c = 88 alınır. Bu değer, bu makara oranında (γ = D_w/D_pw = ' g ') standartlarla karşılaştırılmadı (ISO/TR ' ...
            '1281-1:2021 ve ISO 281:2007, Tablo 7).'];
    end
    s = [s ' Statik yük sayısı (C_0), ISO 76:2006''nın (12) numaralı formülüdür. Makaralar çapının 2,5 katından ' ...
        'uzunsa C gerçekte biraz daha küçüktür (ISO 281:2007, bölüm 7.1.1). Bu etkiyi C değil, L_nm ömrü hesaba katar ' ...
        '(ISO 16281:2025).'];
else
    s = ['The load ratings (C and C_0) follow ISO 281 and ISO 76. The value b_m = 1.1 in the formula is that of the ' ...
        'standard (ISO 281:2007, Table 6). '];
    if abs(gamma - 0.160) < 5e-4
        s = [s 'The geometry factor is f_c = 88, which agrees with ISO/TR 1281-1:2021. For this roller ratio ISO 281 gives a slightly ' ...
            'larger value, 88.5 (Table 7, γ = D_w/D_pw = ' g '). On the other hand C is calculated with the roller ' ...
            'length without its chamfers (L_we). This uses up the difference.'];
    else
        s = [s 'At this roller ratio (γ = D_w/D_pw = ' g ') the geometry factor f_c = 88 was not compared with the standards ' ...
            '(ISO/TR 1281-1:2021 and ISO 281:2007, Table 7).'];
    end
    s = [s ' The static load rating (C_0) is formula (12) of ISO 76:2006. If the rollers are longer than 2.5 times their ' ...
        'diameter, the real C is a little smaller (ISO 281:2007, section 7.1.1). Not C but the life L_nm takes this effect ' ...
        'into account (ISO 16281:2025).'];
end
end
