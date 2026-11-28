function T = texts(lang)
%TEXTS Fixed texts of the report outputs: one table of id, Turkish and English.
%   T = texts(lang) is a struct of the texts of lang ('tr' or 'en'), one field per id.
%   Used by gbd.report.writeHtml (html_*, and label_* / prefix_* to translate the
%   Turkish source texts of gbd.arch.m1.run on the English page), gbd.report.figures
%   (fig_*, part_* by mass output name, group_* by trace entry id with '.' as '_') and
%   gbd.report.writeScript (script_*). Some texts are sprintf formats. The table moves
%   to data/strings.csv with the interface dictionary.

c = {
    % ---- HTML report
    'html_kicker',          'Turboprop redüksiyon dişli kutusu ön tasarımı', 'Preliminary design of a turboprop reduction gearbox'
    'html_title',           'Hesap izi raporu',                     'Calculation trace report'
    'html_status_ok',       'Hesap tamamlandı: bütün kontroller geçti.', 'The run completed: every check passed.'
    'html_status_fail',     'Hesap tamamlanmadı.',                  'The run did not complete.'
    'html_summary',         'Özet',                                 'Summary'
    'html_steps',           'Adımlar',                              'Steps'
    'html_no_trace',        'Hesap izi yok: hesap M1 adımlarına başlamadan durdu.', 'No calculation trace: the run stopped before the M1 steps.'
    'html_formula',         'Formül',                               'Formula'
    'html_note',            'Not:',                                 'Note:'
    'html_inputs',          'Girdiler',                             'Inputs'
    'html_outputs',         'Çıktılar',                             'Outputs'
    'html_checks',          'Kontroller',                           'Checks'
    'html_reference',       'Yöntemin kaynağı:',                    'Reference of the method:'
    'html_quantity',        'Büyüklük',                             'Quantity'
    'html_value',           'Değer',                                'Value'
    'html_unit',            'Birim',                                'Unit'
    'html_source',          'Kaynak',                               'Source'
    'html_check',           'Kontrol',                              'Check'
    'html_condition',       'Koşul',                                'Condition'
    'html_limit',           'Sınır',                                'Limit'
    'html_result',          'Sonuç',                                'Result'
    'html_pass',            'geçti',                                'pass'
    'html_fail',            'kaldı',                                'fail'
    'html_no_checks',       'Bu adımda kontrol yok.',               'This step has no checks.'
    'html_no_checks_short', 'kontrol yok',                          'no checks'
    'html_footer',          'Değerler hesabın kendisinden gelir ve salt okunurdur. Sayılarda ondalık ayırıcı noktadır.', ...
                            'The values come from the run itself and are read-only. Numbers use a decimal point.'
    % ---- source texts of gbd.arch.m1.run: whole design labels and prefixes
    'label_selected',       'seçilen tasarım (iz: select)',         'selected design (trace: select)'
    'label_lightest',       'en hafif geçerli tasarım (m_max_kg sınırının üstünde; iz: mass)', ...
                            'lightest valid design (above the m_max_kg limit; trace: mass)'
    'prefix_parameter',     'parametre:',                           'parameter:'
    'prefix_assumption',    'varsayım:',                            'assumption:'
    'prefix_trace',         'iz:',                                  'trace:'
    % ---- figures
    'fig_view_title',       'M1: kaçık helisel birinci kademe + planet kademesi (seçilen tasarım)', ...
                            'M1: offset helical first stage + planetary stage (selected design)'
    'fig_view_line',        'z_1/z_2 = %d/%d, m_n = %s mm, a_1 = %.2f mm   |   z_s/z_p/z_r = %d/%d/%d, N = %d, m = %s mm   |   toplam kütle %.2f kg', ...
                            'z_1/z_2 = %d/%d, m_n = %s mm, a_1 = %.2f mm   |   z_s/z_p/z_r = %d/%d/%d, N = %d, m = %s mm   |   total mass %.2f kg'
    'fig_pinion',           'pinyon (kaçık, helisel)',              'pinion (offset, helical)'
    'fig_gear',             'birinci kademe çarkı (helisel)',       'first-stage gear (helical)'
    'fig_sun',              'güneş dişlisi',                        'sun gear'
    'fig_planets',          'planetler (%d)',                       'planets (%d)'
    'fig_ring',             'çember dişli (saydam)',                'ring gear (transparent)'
    'fig_carrier',          'taşıyıcı ve planet pimleri (saydam)',  'carrier and planet pins (transparent)'
    'fig_shafts',           'miller ve pervane flanşı',             'shafts and propeller flange'
    'fig_from_turbine',     'güç türbininden',                      'from the power turbine'
    'fig_to_propeller',     'pervaneye',                            'to the propeller'
    'fig_mass_title',       'Kütle dökümü: toplam %.2f kg%s',       'Mass breakdown: total %.2f kg%s'
    'fig_mass_limit',       ', sınır m_{max} = %.2f kg (%s)',       ', limit m_{max} = %.2f kg (%s)'
    'fig_mass_kept',        'geçti',                                'met'
    'fig_mass_over',        'aşıldı',                               'exceeded'
    'fig_mass_note',        'Kaba model: parça kütleleri ana ölçülerden; gövde, aksesuar tahrikleri ve diğer parçalar kaba tahmindir.', ...
                            'Rough model: part masses from the main dimensions; the housing, accessory drives and misc parts are rough estimates.'
    'fig_mass_axis',        'Kütle [kg]',                           'Mass [kg]'
    'fig_from_dimensions',  'ana ölçülerden',                       'from the main dimensions'
    'fig_rough_estimate',   'kaba tahmin',                          'rough estimate'
    'fig_safety_title',     'Emniyet katsayıları ve en düşük değerleri', 'Safety factors and their minimums'
    'fig_safety_axis',      'Emniyet katsayısı [–]',                'Safety factor [–]'
    'fig_value_pass',       'değer (geçti)',                        'value (pass)'
    'fig_value_fail',       'değer (kaldı)',                        'value (fail)'
    'fig_minimum',          'en düşük değer (sınır)',               'minimum (limit)'
    'fig_selected',         'Seçilen tasarım.',                     'Selected design.'
    'fig_trace_design',     'Hesap tamamlanmadı; değerler hesap izindeki tasarımındır.', ...
                            'The run did not complete; the values are those of the design in the trace.'
    'part_m_pinion',        'Pinyon',                               'Pinion'
    'part_m_gear',          'Birinci kademe çarkı',                 'First-stage gear'
    'part_m_sun',           'Güneş dişlisi',                        'Sun gear'
    'part_m_planets',       'Planetler (makaralarıyla)',            'Planets with their rollers'
    'part_m_ring',          'Çember dişli',                         'Ring gear'
    'part_m_carrier',       'Taşıyıcı',                             'Carrier'
    'part_m_shafts',        'Miller ve pervane flanşı',             'Shafts and propeller flange'
    'part_m_bearings',      'Ana rulmanlar',                        'Main bearings'
    'part_m_housing',       'Gövde (döküm alüminyum)',              'Housing (cast aluminium)'
    'part_m_accessory',     'Aksesuar tahrikleri',                  'Accessory drives'
    'part_m_misc',          'Diğer (sızdırmazlık, jet, boru, cıvata, sensör)', 'Misc (seals, jets, tubes, bolts, sensors)'
    'group_stage1',         'Birinci kademe (kaçık helisel)',       'First stage (offset helical)'
    'group_stage2',         'Planet kademesi',                      'Planetary stage'
    'group_layout_shafts',  'Miller',                               'Shafts'
    'group_layout_bearings', 'Planet rulmanı',                      'Planet bearing'
    % ---- MATLAB script (the script is written in Turkish)
    'script_title',         'Turboprop redüksiyon dişli kutusu ön tasarımı (M1): hesabı yeniden üreten betik.', ...
                            'Preliminary design of a turboprop reduction gearbox (M1): script that reproduces the run.'
    'script_about',         ['gbd.report.writeScript ile yazıldı. S, parametre modelinin bağımsız girdilerini tutar; ' ...
                             'gbd.run(S) türetilen değerleri yeniden hesaplar ve M1 tasarımını hesap iziyle birlikte ' ...
                             'verir; özet ekrana yazılır. Bir değeri değiştirip betiği yeniden çalıştırarak sonucun ' ...
                             'nasıl değiştiğini görebilirsiniz.'], ...
                            ['Written by gbd.report.writeScript. S holds the independent inputs of the parameter ' ...
                             'model; gbd.run(S) computes the derived values again and gives the M1 design with its ' ...
                             'calculation trace; the summary is shown. Change a value and run the script again to ' ...
                             'see how the result changes.']
    'script_path',          ['turboprop-gearbox-designer klasörü MATLAB yolunda olmalı ya da betik o klasörden ' ...
                             'çalıştırılmalı; gbd_setup diğer klasörleri yola ekler.'], ...
                            ['The turboprop-gearbox-designer folder must be on the MATLAB path, or the script run ' ...
                             'from it; gbd_setup adds the other folders.']
    'script_decimal',       'Sayılarda ondalık ayırıcı noktadır.',  'Numbers use a decimal point.'
    'script_step1',         'Adım 1: tasarım sürücüleri',           'Step 1: design drivers'
    'script_step2',         'Adım 2: ikincil veriler',              'Step 2: secondary data'
    'script_step3',         'Adım 3: kısıtlar ve hedef',            'Step 3: constraints and objective'
    'script_derived',       'Türetilen değerler (gbd.run bunları yeniden hesaplar; burada yalnızca bilgi için):', ...
                            'Derived values (gbd.run computes them again; shown for information only):'
    'script_choices',       'seçenekler',                           'choices'
    'script_source',        'kaynak',                               'source'
    'script_not_given',     'verilmedi',                            'not given'
    };
col = 2 + strcmp(checkLang(lang), 'en');
T = cell2struct(c(:, col), c(:, 1), 1);
end
