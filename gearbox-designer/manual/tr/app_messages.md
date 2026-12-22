# İletiler ve yapılacaklar

Uygulama bir sorunu gördüğünde üç şey yazar: sorunun ne olduğunu, değerin hangi yöne değişmesi gerektiğini ve izin verilen aralığı. Bu ek iletileri nerede göründüklerine göre sıralar. İletilerde … görünen yere uygulama o anki sayıyı ya da adı yazar; yapılacak işin başındaki …, değişmesi gereken girdinin adıdır.

Hesap araçlarında her iletinin bir önem derecesi vardır:

| Derece | Anlamı |
| --- | --- |
| {{ui page_severity_error}} | Hesap yapılamadı ya da sonuç geçersiz. Önce bunu düzeltin. |
| {{ui page_severity_warning}} | Hesap yapıldı, ama bir sınır aşıldı ya da bir kabul zorlandı. |
| {{ui page_severity_info}} | Sonucu değiştirmeyen bir bilgi. |

Bir kontrolün durumu {{ui page_state_not_evaluated}} ise o kontrol geçmiş sayılmaz. Nedeni yanındaki {{ui page_col_reason}} sütununda yazar.

## Motor ve görev girdileri

Bir sayı aralığının dışındaysa ya da başka bir girdiyle çelişiyorsa alan işaretlenir ve {{ui ui_compute}} düğmesi kapalı kalır. İleti, çelişkiyi tek başına çözebilecek her girdiyi ayrı bir satırda, sınır değeriyle birlikte önerir. Girdinin adına tıklayınca o alana gidilir.

| Girdi | Neden çelişir | Ne yapılır |
| --- | --- | --- |
| {{param P_MC_kW}} | Kalkış gücünden büyük. | Sürekli gücü kalkış gücüne ya da altına indirin. |
| {{param P_req_kW}} | Motor bu gücü en sıcak günde veremez. | İstenen gücü ya da en sıcak günü düşürün, pisti alçaltın ya da daha güçlü bir motor seçin. |
| {{param flat_pct}} | Gücü en sıcak güne kadar korumak için az, ya da uçağın istediği güce inmeyecek kadar çok. | İndirimi yazılan aralığa getirin. Aralık boşsa motor bu istek için yetersizdir. |
| {{param V_cruise_kmh}} | Uçağın hızı tek başına uç Mach sınırına ulaşıyor; hiçbir pervane devri uygun olmaz. | Seyir hızını düşürün ya da {{param M_tip_max}} değerini gözden geçirin. |
| {{param n_prop_rpm}} | Oran, mimarilerin oran penceresinin dışında kalıyor. | Yazılan aralıkta bir devir girin ya da başka bir mimariye izin verin. |
| {{param n_prop_rpm}} | Uç Mach sınırı seyirde ya da kalkışta aşılıyor. | Devri düşürün ya da daha küçük çaplı bir pervane seçin. |
| {{param architecture}} | Mimari, istenen eksenle ya da dönüş yönüyle uyuşmuyor. | {{ui choice_architecture_auto}} seçin ya da eksen ve dönüş yönü girdilerini değiştirin. |
| {{param prop_blades}}, {{param planet_counts}} | Tam sayı değil. | Bir tam sayı girin. |

Sayı biçimiyle ilgili iletiler:

| İleti | Ne yapılır |
| --- | --- |
| {{ui ui_bad_number}} | Türkçe arayüzde ondalık için virgül kullanın. |
| {{ui ui_group_read}} | Yazdığınız nokta binlik ayırıcı olarak okundu. Ondalık istiyorsanız virgülle yazın. |
| {{ui ui_one_number}} | Alan tek bir sayı alır. Birden çok değer yalnız planet sayılarında yazılır. |

## Tasarım bulunamadığında

Girdiler uygun olduğu hâlde hiçbir tasarım çıkmayabilir. İleti, takımların hangi koşulda elendiğini sayılarıyla yazar ve en çok takımı eleyen koşulda ulaşılan en iyi değeri verir. Bu değer sınıra yakınsa küçük bir değişiklik yeter, uzaksa mimari ya da görev uygun değildir.

| Neden | Ne yapılır |
| --- | --- |
| hiçbir mimari elemeden geçmedi | Eksen, dönüş yönü ya da pervane devrini değiştirin: {{ref method_screening}}. |
| bütün diş sayısı kurallarını sağlayan takım yok | Pervane devrini biraz değiştirin ya da {{param planet_counts}} girdisine başka sayılar ekleyin. |
| dişli emniyet katsayıları | Daha dayanımlı bir dişli çeliği seçin ya da istenen emniyet katsayılarını gözden geçirin. |
| planet boşluğu | Daha az planet deneyin. |
| planet rulmanı ömrü ya da statik emniyeti | {{param planet_bearing}} girdisini {{ui choice_planet_bearing_plain}} yapın, istenen ömrü gözden geçirin ya da daha çok planet deneyin. |
| planet yatağının yağ filmi, ortalama basıncı ya da yağ çıkış sıcaklığı | Daha çok planet deneyin, yağ giriş sıcaklığını düşürün. İzin verilen basıncı yalnız yatak üreticisinin verisiyle artırın. |
| bir mil için uygun çap yok | Pervanenin itkisini, kütlesini ve atalet momentini denetleyin. |
| bir ana rulmanda DN sınırı aşılıyor | Mil devri bu çap için çok yüksek: başka bir mimari ya da daha küçük bir tork gerekir. |
| bir milde kritik hız payı sağlanmıyor | Pervanenin kütlesini denetleyin. |
| bir dişlinin dip dairesi milinin içinde kalıyor | Dişli, milinin yüküne göre küçük kalmıştır. {{param m_min_mm}} değerini büyütün ya da istenen çukurlaşma emniyetini artırın; ikisi de daha büyük bir dişli verir. |
| eksen kaçıklığı kuralları | {{param offset_min_mm}} değerini iletinin yazdığı değere düşürün. |
| çevre hızı sınırı | M1'de {{param stage1_tooth}} girdisini {{ui choice_stage1_tooth_helical}} yapın (helisel dişin sınırı daha yüksektir) ya da başka bir mimari deneyin. |

## Tasarım uyarıları

Hesap bir tasarım verdiğinde {{tool design.result}} sayfasında görünürler. Tasarımı geçersiz kılmazlar, ayrıntılı tasarımda bakılması gereken yerleri gösterirler.

{{messages design}}

## Hesap araçları

### Bütün araçlarda

| İleti | Ne yapılır |
| --- | --- |
| {{ui calc_input_missing}} | {{ui calc_input_missing_action}} |
| {{ui calc_input_low}} | {{ui calc_input_low_action}} |
| {{ui calc_input_high}} | {{ui calc_input_high_action}} |
| {{ui calc_input_integer}} | {{ui calc_input_integer_action}} |
| {{ui calc_input_choice}} | {{ui calc_input_choice_action}} |
| {{ui calc_input_table}} | {{ui calc_input_table_action}} |

{{ui page_from_design}} düğmesi kapalıysa nedeni düğmenin ipucunda yazar:

| İpucu | Ne yapılır |
| --- | --- |
| {{ui page_tip_from_design_none}} | Önce bir tasarım hesaplayın. |
| {{ui page_tip_from_design_failed}} | Tasarımın iletisindeki sorunu giderin. |
| {{ui page_tip_from_design_stale}} | Tasarımı yeniden hesaplayın. |
| {{ui page_tip_from_design_empty}} | Değerleri elle girin; seçilen mimaride bu parça yoktur. |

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

## Proje dosyası

| İleti | Ne yapılır |
| --- | --- |
| {{ui project_err_json}} | Uygulamanın kaydettiği bir dosya seçin (uzantısı `.rgbproj.json`). |
| {{ui project_err_schema}} | Uygulamanın kaydettiği bir dosya seçin. |
| {{ui project_err_version}} | Uygulamanın yeni sürümünü kurun. |
| {{ui project_err_write}} | Başka bir klasör seçin ya da dosyayı açık tutan programı kapatın. |
| {{ui project_note_input}} | Bir şey yapmanız gerekmez. Dosya daha eski bir sürümle yazılmıştır ve o girdi artık yoktur. |
| {{ui project_note_value}} | Girdinin değerini denetleyin ve gerekirse yeniden yazın. |

## Beklenmeyen hata

Uygulama beklemediği bir hatayla karşılaşırsa bunu durum satırında yazar ve çalışmayı sürdürür. {{ui project_about_button}} penceresindeki {{ui project_about_report}} düğmesi, hatanın iletisini ve sürüm bilgilerini bir ZIP dosyasına yazar. Kullanıcı adınız ve kullanıcı klasörünüzün yolu dosyada gizlenir.
