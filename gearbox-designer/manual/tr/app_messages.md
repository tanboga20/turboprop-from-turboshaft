# Mesajlar ve yapılacaklar

Uygulama bir sorun gördüğünde sana üç şey söyler. Sorunun ne olduğunu, değerin ne yöne değişmesi gerektiğini ve izin verilen aralığı yazar. Bu bölüm mesajları göründükleri yere göre sıralar.

Mesajlarda … yazan yere uygulama o anki sayıyı ya da adı koyar. Yapılacak işin başındaki …, değiştirmen gereken girdinin adıdır.

Hesap sayfalarında her mesajın bir önem derecesi vardır:

| Derece | Anlamı |
| --- | --- |
| {{ui page_severity_error}} | Hesap yapılamadı ya da sonuç geçersiz. Önce bunu düzelt. |
| {{ui page_severity_warning}} | Hesap yapıldı ama bir sınır aşıldı ya da bir varsayım zorlandı. |
| {{ui page_severity_info}} | Bilmen gereken bir ayrıntıdır. Sonucu değiştirmez. |

Bir kontrolün yanında {{ui page_state_not_evaluated}} yazıyorsa o kontrol uygun sayılmaz. Nedeni {{ui page_col_reason}} sütunundadır.

## Motor ve görev girdileri

Bir sayı izin verilen aralığın dışında olabilir ya da başka bir girdiyle çelişebilir. O zaman uygulama alanı işaretler ve {{ui ui_compute}} düğmesini kapatır. Mesaj, sorunu tek başına çözebilecek her girdiyi ayrı bir satırda yazar. Yanında o girdinin sınırını da görürsün. Girdinin adına tıklarsan o alana gidersin.

| Girdi | Sorun ne? | Ne yapmalı? |
| --- | --- | --- |
| {{param P_MC_kW}} | Kalkış gücünden büyüktür. | Sürekli gücü azalt. En çok kalkış gücü kadar olabilir. |
| {{param P_req_kW}} | Motor bu gücü en sıcak günde veremez. | İstenen gücü ya da en yüksek sıcaklığı azalt. Daha alçak bir pist ya da daha güçlü bir motor da seçebilirsin. |
| {{param flat_pct}} | Motor bu oranla en sıcak günde aynı gücü veremez. Ya da güç uçağın istediğinin altına iner. | Oranı mesajdaki aralığa getir. Aralık boşsa motor bu istek için yetersizdir. |
| {{param V_cruise_kmh}} | Uçağın hızı tek başına uç Mach sınırına ulaşır. Hiçbir pervane devri uygun olmaz. | Seyir hızını azalt. {{param M_tip_max}} değerinin doğru olup olmadığına da bak. |
| {{param n_prop_rpm}} | Gereken oran, dişli düzenlerinin verebildiği aralığın dışındadır. | Mesajdaki aralıkta bir devir gir ya da başka düzenlere de izin ver. |
| {{param n_prop_rpm}} | Pervane uçları seyirde ya da kalkışta Mach sınırını aşar. | Devri azalt ya da çapı daha küçük bir pervane seç. |
| {{param architecture}} | Seçilen düzen, istenen pervane eksenine ya da dönüş yönüne uymaz. | {{ui choice_architecture_auto}} seç. Ya da eksen ve dönüş yönü girdilerini değiştir. |
| {{param prop_blades}}, {{param planet_counts}} | Değer tam sayı değildir. | Bir tam sayı gir. |

Sayının yazılışıyla ilgili mesajlar şunlardır:

| Mesaj | Ne yapmalı? |
| --- | --- |
| {{ui ui_bad_number}} | Uygulama Türkçeyken ondalık için virgül kullan. |
| {{ui ui_group_read}} | Yazdığın nokta binlikleri ayırdı. Ondalık bir sayı istiyorsan virgülle yaz. |
| {{ui ui_one_number}} | Bu alan tek bir sayı alır. Yalnız planet sayısı alanına birden çok değer yazabilirsin. |

## Tasarım bulunamadığında

Girdiler kabul edilse bile hiçbir tasarım çıkmayabilir. Mesaj en çok neyin engel olduğunu ve en iyi denemede ulaşılan değeri yazar. Bu değer sınıra yakınsa küçük bir değişiklik yeter. Uzaksa düzen ya da görev bu motor için uygun değildir.

| Neden | Ne yapmalı? |
| --- | --- |
| Hiçbir düzen istenen eksene, dönüş yönüne ve orana uymuyor. | Ekseni, dönüş yönünü ya da pervane devrini değiştir: {{ref method_screening}}. |
| Diş sayısı kurallarının hepsini sağlayan seçenek yok. | Pervane devrini biraz değiştir. {{param planet_counts}} girdisine başka sayılar da ekleyebilirsin. |
| Dişlilerin emniyet katsayıları yetmiyor. | {{param gear_steel}} alanında daha dayanıklı çeliği seç. O zaten seçiliyse daha düşük bir güç ya da tork sınırı gir. |
| Planetler arasındaki boşluk yetmiyor. | Daha az planet dene. |
| Planet rulmanının ömrü yetmiyor. | {{param planet_bearing}} alanında {{ui choice_planet_bearing_plain}} seçeneğini seç ya da {{param L10_req_h}} değerini azalt. |
| Planet rulmanının statik emniyeti yetmiyor. | {{param planet_bearing}} alanında {{ui choice_planet_bearing_plain}} seçeneğini seç. |
| Kaymalı planet yatağının yağ filmi, basıncı ya da yağ sıcaklığı uygun değil. | Daha çok planet dene ya da {{param T_oil_in_C}} değerini azalt. {{param p_plain_MPa}} değerini yalnız yatak üreticisinin verisi varsa artır. |
| Bir mil, izin verilen en büyük çapta bile yetmiyor. | Daha düşük bir güç ya da tork sınırı dene. Pervane milinde pervanenin kütlesini ve momentlerini üreticisinin verisiyle gir. |
| Bir ana rulman DN sınırını aşıyor. | Pervane milinde {{param n_prop_rpm}}, diğer millerde {{param n_out_rpm}} değerini azalt. |
| Bir mil kritik devrine fazla yakın dönüyor. | Pervane milinde {{param overhang_mm}}, diğer millerde {{param n_out_rpm}} değerini azalt. |
| Bir dişlinin diş dibi dairesi milinin içinde kalıyor. | Dişli, milinin yüküne göre küçük kalmıştır. {{param m_min_mm}} ya da {{param SH_min}} değerini artır. İkisi de daha büyük bir dişli verir. |
| Eksen kaçıklığı istenen değere ulaşmıyor. | {{param offset_min_mm}} değerini mesajdaki değere indir. |
| Dişlerin çevre hızı sınırı aşıyor. | M1 düzeninde {{param stage1_tooth}} alanında {{ui choice_stage1_tooth_helical}} seçeneğini seç. Helisel dişin sınırı daha yüksektir. Başka bir düzen de deneyebilirsin. |

## Tasarımla ilgili uyarılar

Uygulama bir tasarım bulduysa bu uyarılar {{tool design.result}} sayfasında görünür. Tasarımı geçersiz yapmazlar. Ayrıntılı tasarımda nereye bakman gerektiğini gösterirler.

{{messages design}}

## Hesap sayfaları

### Bütün hesap sayfalarında

| Mesaj | Ne yapmalı? |
| --- | --- |
| {{ui calc_input_missing}} | {{ui calc_input_missing_action}} |
| {{ui calc_input_low}} | {{ui calc_input_low_action}} |
| {{ui calc_input_high}} | {{ui calc_input_high_action}} |
| {{ui calc_input_integer}} | {{ui calc_input_integer_action}} |
| {{ui calc_input_choice}} | {{ui calc_input_choice_action}} |
| {{ui calc_input_table}} | {{ui calc_input_table_action}} |

{{ui page_from_design}} düğmesi kapalıysa fareyi üstüne getir. Nedeni orada yazar:

| Neden | Ne yapmalı? |
| --- | --- |
| {{ui page_tip_from_design_none}} | Önce bir tasarım hesapla. |
| {{ui page_tip_from_design_failed}} | {{tool design.result}} sayfasındaki sorunu gider. |
| {{ui page_tip_from_design_stale}} | Tasarımı yeniden hesapla. |
| {{ui page_tip_from_design_empty}} | Değerleri elle gir. Seçilen düzende bu parça yoktur. |

### {{tool calc.gearpair}}

{{messages gearpair}}

### {{tool calc.planetary}}

{{messages planetary}}

### {{tool calc.bearing}}

{{messages bearing}}

### {{tool calc.plainbearing}}

{{messages plainbearing}}

### {{tool calc.shaft}}

{{messages shaft}}

### {{tool calc.shafthub}}

{{messages shafthub}}

### {{tool calc.bolt}}

{{messages bolt}}

### {{tool calc.efficiency}}

{{messages efficiency}}

### {{tool calc.lube}}

{{messages lube}}

### {{tool calc.fits}}

{{messages fits}}

### {{tool calc.gdt}}

{{messages gdt}}

### {{tool calc.stack}}

{{messages stack}}

### {{tool calc.thermal}}

{{messages thermal}}

### {{tool calc.film}}

{{messages film}}

### {{tool calc.special}}

{{messages special}}

### {{tool calc.noise}}

{{messages noise}}

### {{tool calc.blade}}

{{messages blade}}

## İleri analiz

### {{tool advanced.torsion}}

{{messages torsion}}

### {{tool advanced.toothfea}}

{{messages toothfea}}

### {{tool advanced.carrierfea}}

{{messages carrierfea}}

### {{tool advanced.housingfea}}

{{messages housingfea}}

### {{tool advanced.housingtherm}}

{{messages housingtherm}}

## Proje dosyası

| Mesaj | Ne yapmalı? |
| --- | --- |
| {{ui project_err_json}} | Uygulamanın kaydettiği bir dosya seç. Uzantısı `.rgbproj.json` olmalıdır. |
| {{ui project_err_schema}} | Uygulamanın kaydettiği bir dosya seç. |
| {{ui project_err_version}} | Uygulamanın yeni sürümünü kur. |
| {{ui project_err_write}} | Başka bir klasör seç ya da dosyayı açık tutan programı kapat. |
| {{ui project_note_input}} | Bir şey yapman gerekmez. Dosya daha eski bir sürümle yazılmıştır ve bu girdi artık yoktur. |
| {{ui project_note_value}} | Girdinin değerini kontrol et ve gerekirse yeniden yaz. |

## Beklenmeyen bir hata olursa

Uygulama bunu durum satırında yazar ve çalışmaya devam eder. {{ui project_about_button}} penceresini aç ve {{ui project_about_report}} düğmesine bas. Uygulama hatanın mesajını ve sürüm bilgilerini bir ZIP dosyasına yazar. Kullanıcı adın ve kullanıcı klasörünün yolu dosyada görünmez.
