function [tr, en] = stepReference(id, kind)
%STEPREFERENCE The references of a shared step of the architecture runs, in both languages.
%   [tr, en] = gbd.arch.entries.stepReference(id)
%   [tr, en] = gbd.arch.entries.stepReference(id, 'parallel')
%
%   The sources a shared step of the architecture runs cites, the same for each. id is
%   'layout.shafts', 'layout.bearings' or 'layout.critical'; tr and en its
%   references in Turkish and in English, as the field reference_tr and reference_en of
%   its entry (gbd.arch.entries.texts). The reference of layout.bearings of the planetary
%   architectures (M1, M2, M4) cites the planet bearing model too; kind 'parallel' gives that
%   of an architecture without a planetary stage (M0, M3), which cites the model of the main
%   bearings alone. The other steps have the same references for both kinds. gbd.arch.m0.run,
%   gbd.arch.m1.run, gbd.arch.m2.run, gbd.arch.m3.run and gbd.arch.m4.run take them from
%   here. The calculations themselves are those of the folder sizing: shaft_check.m and
%   size_shaft.m (shafts), planet_bearing.m, bearing_req.m and rgb_layout.m (bearings) and
%   critical_speed.m (critical speeds).
%   Errors: gbd:arch:step for another id, gbd:arch:kind for another kind.

if nargin < 2
    kind = 'planetary';
end
if ~any(strcmp(kind, {'planetary', 'parallel'}))
    error('gbd:arch:kind', 'The kind of a step reference is ''planetary'' or ''parallel'', not "%s".', kind);
end
switch id
    case 'layout.shafts'
        tr = ['Budynas ve Nisbett, Shigley''s Mechanical Engineering Design, 11. baskı (Goodman yorulma ölçütü ' ...
            've Marin katsayıları); EASA CS-23, Amendment 4, CS 23.371(a), PDF s. 36, ve AMC 23.371(a), PDF ' ...
            's. 178 (limit yükte jiroskopik moment ve 1P momenti); uygulamanın varsayımı: miller sonsuz yorulma ' ...
            'ömrüne göre boyutlandırılır'];
        en = ['Budynas and Nisbett, Shigley''s Mechanical Engineering Design, 11th edition (Goodman fatigue ' ...
            'criterion and Marin factors); EASA CS-23, Amendment 4, CS 23.371(a), PDF p. 36, and AMC 23.371(a), ' ...
            'PDF p. 178 (gyroscopic and 1P moment at limit load); assumption of the app: the shafts are sized ' ...
            'for infinite fatigue life'];
    case 'layout.bearings'
        tr = ['ISO 281:2007, temel dinamik yük sayısı ve temel ömür (L_10 = (C/P)^p); ISO 76:2006, temel ' ...
            'statik yük sayısı (C_0, s_0)'];
        en = ['ISO 281:2007, basic dynamic load rating and basic rating life (L_10 = (C/P)^p); ISO 76:2006, ' ...
            'basic static load rating (C_0, s_0)'];
        if strcmp(kind, 'planetary')
            tr = [tr '; ISO/TR 1281-1:2021 (planet rulmanının geometri katsayısı f_c)'];
            en = [en '; ISO/TR 1281-1:2021 (geometry factor f_c of the planet bearing)'];
        end
    case 'layout.critical'
        tr = ['Springer Handbook of Mechanical Engineering (2021), bölüm 15.3.5, denklem 15.80 ve s. 551 (bir kütlenin kritik ' ...
            'devri ve ondan en az %20 uzaklık); uygulamanın varsayımı: yataklar rijittir, kütlelerin kritik devirleri ' ...
            'Dunkerley formülüyle birleştirilir'];
        en = ['Springer Handbook of Mechanical Engineering (2021), chapter 15.3.5, equation 15.80 and p. 551 (the critical speed ' ...
            'of one mass and a distance of at least 20 % from it); assumption of the app: the bearings are rigid and ' ...
            'the critical speeds of the masses are combined by Dunkerley''s formula'];
    otherwise
        error('gbd:arch:step', 'No shared references for the step "%s".', id);
end
end
