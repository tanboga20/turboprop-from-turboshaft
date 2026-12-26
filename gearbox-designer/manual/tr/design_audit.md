# {{tool design.audit}}

## Ne işe yarar

Bu sayfa “bu tasarım bütün koşulları sağlıyor mu?” sorusunu yanıtlar. Uygulama tasarımı ararken yalnız dişleri, milleri ve rulmanları kontrol eder. Burada onlara yağ, sıcaklık, titreşim, bağlantılar, gövde ve üretim de katılır.

En altta her koşulun yanında değeri, sınırı ve sınırın kaynağı durur. Böylece bir şeyin unutulup unutulmadığını tek bir sayfadan görürsün.

## Ne zaman kullanılır

- Bir tasarımı beğendiğinde kullan. CATIA parçalarına ve raporlara geçmeden önce buraya bak.
- {{tool design.goals}} sayfasında başka bir tasarım seçtikten sonra kullan.
- Birine “bu tasarım neden güvenli?” sorusunu yanıtlarken kullan.

> Dikkat: Bu sayfa bir ön tasarım kontrolüdür. Bütün koşullar uygun çıksa bile uçuşa elverişlilik belgesi yerine geçmez. Belge için yetkili kurumun istediği deneyler gerekir.

## Girdiler

Tasarımın kendisi için burada bir değer girmezsin. İki şeyi ayarlayabilirsin:

- **{{ui auditpage_auto}}.** Bu kutuyu işaretlersen her hesaptan sonra 10–35 dakika beklersin. Girdilerle oynarken kapalı tut, son tasarımda aç.
- **{{ui auditpage_own}}.** Çalıştığın şirketin sınırı farklıysa onu girersin. Tabloda koşulun satırına tıkla, alan orada açılır. {{ui auditpage_own_source}} alanına sınırın geldiği belgeyi yaz. {{ui auditpage_own_reset}} düğmesi uygulamanın sınırını geri getirir.

Bir koşul uygun çıksın diye sınırını gevşetme. Sınırın bir belgesi yoksa sonucun da bir anlamı kalmaz.

## Adım adım

1. Tasarımı hesapla. Hızlı kontrol kendiliğinden çalışır ve birkaç saniye sürer.
2. Bu sayfayı aç ve üstteki yanıtı oku. Kaç koşulun sağlanmadığını ve kaçının değerlendirilemediğini yazar.
3. {{ui auditpage_head_fail}} başlığının altındaki kartları sırayla oku. Tasarımı eleyen koşullar önce gelir.
4. Bir karttaki çarelere bak. Kütle eklemeyenle başla.
5. Tasarımın hızlı kontrolden geçince {{ui auditpage_run_final}} düğmesine bas. Uygulama önce gövdenin duvarlarını ve planet taşıyıcıyı boyutlandırır. Sonra gerilmeleri ve sıcaklıkları hesaplar. Bu, motora ve bilgisayara göre 10–35 dakika sürer.
6. {{ui auditpage_head_table}} tablosunun üstündeki {{ui auditpage_word_not_evaluated}} düğmesine bas. Kalan satırların nedenlerini oku ve eksik olan veriyi bulmaya çalış.
7. Sağ üstteki {{ui page_export_pdf}} düğmesiyle sayfanın raporunu yaz.

{{shot design_audit_page}}

## Sonucu okumak

Kontrol bitince üstteki yanıt dört türlü olabilir. “Evet” bütün kontrol edilebilen koşulların sağlandığını söyler. “Evet, ama” yalnız küçük koşulların sağlanmadığını söyler. “Şimdilik evet” yalnız hızlı kontrolün bittiğini anlatır. “Hayır” tasarımı eleyen en az bir koşulun sağlanmadığı anlamına gelir. Kontrolü durdurursan yanıt “Daha bilinmiyor” olur.

Tablodaki {{ui auditpage_col_state}} sütunu beş farklı yazı taşır:

| Yazı | Anlamı | Ne yapmalısın? |
| --- | --- | --- |
| {{ui auditpage_word_pass}} | Değer sınırının içindedir. | {{ui auditpage_col_margin}} sütununa bak. Payı az olanı not et. |
| {{ui auditpage_word_cured}} | Uygulama bir önlem ekledi ve koşul onunla sağlandı. | {{ui auditpage_head_cures}} tablosunda ne eklendiğini oku. |
| {{ui auditpage_word_fail}} | Değer sınırını aşmıştır. | Kartındaki çarelerden birini uygula. |
| {{ui auditpage_word_not_evaluated}} | Kontrol yapılamadı. Bu, uygun demek değildir. | Satırı aç ve nedenini oku. |
| {{ui auditpage_word_info}} | Bir sınırı yoktur. | Şirketinin sınırı varsa gir. |

Bir satıra tıklarsan koşulun ne anlama geldiğini, sınırın nereden geldiğini ve hangi parçada en kötü çıktığını okursun. Oradaki düğme hesabı kendi sayfasında açar.

**{{ui auditpage_col_origin}}** Bir yönetmelikten ya da standarttan gelen sınır tartışılmaz. {{ui audit_origin_assumption}} yazan bir sınırı ise kendi belgenle değiştirebilirsin.

### Kontrol uygun değilse

1. Önce kartta yazan nedeni oku. Hangi parçada ve hangi yük durumunda olduğunu bul.
2. Çare bir girdiyi değiştirmekse {{tool design.engine}} sayfasına dön ve yeniden hesapla.
3. Çare başka bir tasarımsa {{tool design.goals}} sayfasında daha büyük payı olan bir tasarım ara.
4. Dişli gövdesi satırında jant ve perde kalınlığı için alanlar vardır. Uygulama daha kalın bir parça öneriyorsa değeri orada hazır durur. İstersen değiştir, sonra {{ui audit_gear_try}} düğmesine bas. Uygulama bu kalınlıklarla yeni bir tasarım hesaplar ve kontrol eder. {{tool design.compare}} sayfası iki tasarımı yan yana gösterir ve hangisinin kalacağını sorar. Sen yanıtlayana kadar eski tasarımın değişmez.
5. Yalnızca uyarı olan bir koşul için tasarımı değiştirmen gerekmez. Onu raporunda yaz.

## Örnek

T700 örneğinin dişli kutusunun kütlesi {{value study.mass}} çıkar. Hesaptan sonra bu sayfayı açtığında hızlı kontrol bitmiştir. Resimde yanıtın altındaki sayılara bak.

Değerlendirilemeyen koşulların çoğu ayrıntılı kontrolü bekler. Kalanlar için bir veri eksiktir ya da uygulama o hesabı yapamaz. Bu yüzden iki kontrol de bitince bile tabloda değerlendirilemeyen satırlar görebilirsin. Raporunda bunları gizleme, neden kaldıklarını yaz.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Yanıt daha bilinmiyor diyor | Kontrol çalışmamış ya da yarıda durdurulmuştur. | {{ui auditpage_run_fast}} düğmesine bas. |
| Kontrol eski tasarıma ait yazıyor | Bir girdi değişti. | Tasarımı yeniden hesapla. |
| Hızlı kontrolde uygun, ayrıntılıda uygun değil | Gövde esner ve ısınır. Dişler bu yüzden eğik basar. | Karttaki çareyi oku ve {{tool advanced.housingfea}} sayfasına bak. |
| Bir satırda türbin verisi bilinmiyor yazıyor | Motorun türbin atalet verisi yayımlanmamıştır. | Üreticiden iste. Başka bir motorun değerini yazma. |

- Aksesuar dişli kutusunun koşulları için önce {{tool design.agb}} sayfasında o kutuyu hesapla.
- Girdiğin sınırlar projeyle birlikte saklanır ve sayfada senin değerin olarak işaretlenir.
