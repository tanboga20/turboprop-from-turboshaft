# {{tool design.engine}}

## Ne işe yarar

Bütün tasarım bu sayfadaki değerlerden doğar. Motorun gücünü, pervanenin devrini ve uçağın ne istediğini burada yazarsın. Uygulama bunlardan dişlilerin taşıyacağı torku ve dişli oranını bulur.

Tasarımı da buradan başlatırsın. {{ui ui_compute}} düğmesi beş dişli düzenini tarar ve hedefine uyan dişli kutusunu gösterir.

## Ne zaman kullanılır

- Yeni bir projeye buradan başla.
- Motor, pervane ya da uçak değiştiğinde buraya dön.
- Bir sonuç yetersiz çıktığında, değiştireceğin girdi çoğu zaman bu sayfadadır.

Girdileri hangi sırayla toplayacağını ve kararları nasıl vereceğini {{ref flow_engine}} bölümü anlatır.

## Girdiler

Girdiler üç adımdadır. Bir adım tamamlanınca sonraki açılır:

| Adım | Ne sorar? |
| --- | --- |
| {{ui ui_step1}} | Motor ne veriyor, uçak ne istiyor, mil nerede? |
| {{ui ui_step2}} | Pervane, uçuş ve dişlere gelen yükler nasıl? |
| {{ui ui_step3}} | Sonuç ne kadar güvenli olmalı ve neye göre seçilmeli? |

Her alanın yanında birimi ve o anda izin verilen aralığı yazar. Aralık, önce girdiğin değerlere göre daralır. {{ui ui_required}} yazan alan boş kalamaz. {{ui ui_optional}} yazan alanı boş bırakırsan uygulama yerine ne kullandığını yazar.

Üç yardımcı liste yazma işini kısaltır:

- {{ui ui_example}} listesi, kütüphanedeki bir motorun bütün değerlerini kaynaklarıyla yazar.
- {{ui ui_load_example}} listesi aynı işi sayfanın altından yapar.
- {{ui ui_propeller}} listesi yalnız pervanenin değerlerini doldurur. Kendi değerlerini yazmak için {{ui ui_custom_propeller}} satırını seç.

Motorlar ve pervaneler listede sınıflara ayrılır. Listenin altındaki küçük kutudan sınıfları değiştirebilirsin: motorları gerçek kutusunun yayımlanan verisine, güce ya da mil düzenine göre, pervaneleri güce, pal sayısına ya da pal malzemesine göre sıralar. Kalın yazılan sınıf adları seçilemez.

Motorun gücü belli olunca pervane listesi yeniden sıralanır:

1. Motorun gücünü ve tasarımın devrini belgesine göre taşıyan pervaneler
2. {{ui library_head_ask}}: güç sınırı yayımlanmamış ya da torku belgesindekinden büyük olanlar
3. {{ui library_head_no}}: motoru taşıyamayanlar. Nedeni aynı satırda yazar.

Uygulama verimi ve gürültüyü burada karşılaştırmaz. Listede olmayan bir pervane de kullanabilirsin. Değerlerini üreticisinin belgesinden gir.

Seçtiğin motorun altında, gerçek dişli kutusundan neyin yayımlandığı ve uygulamanın bulduğu tasarım yan yana yazar.

### Motorun bir turboşaftsa

Turboşaft, helikopterler için yapılan motordur. Gücünü yüksek devirli bir milden verir ve pervane dişli kutusu yoktur. Uygulama bu kutuyu sıfırdan tasarlar. Böyle bir dönüşüm gerçekte de yapıldı: CT7 turboprop ailesi T700’den türetildi, ilk büyük değişiklik pervane dişli kutusunun eklenmesiydi (ASME 84-GT-257, s. 1 ve 2).

Motorun belgesinden şunları al:

- {{param P_TO_kW}} ve {{param P_MC_kW}}, çıkış milinde
- {{param n_out_rpm}}, güç türbininin çıkış milindeki devri
- {{param T_lim_Nm}}, varsa kısa süreli sınırlarla birlikte
- Türbinin atalet momenti, burulma titreşimini hesaplayacaksan

Pervaneyi, uçağı ve görevi kendin seçersin. Motorun belgesi bunları vermez.

Uygulama dişli kutusunu tasarlar. Dönüşümün şu işleri onun dışında kalır:

- **Motorun bağlantıları:** Pervanenin itkisi motorun taşıyıcı noktalarına biner, bu noktalar yeni yük için hesaplanmalıdır.
- **Pervane kontrolü:** Motorun kontrol sistemi pervanenin devrini ve pal açısını da yönetmelidir.
- **Motorun yağı:** Motor yeni konumunda da yağını emebilmeli ve geri toplayabilmelidir.
- **Sertifika:** Turbopropa dönüşen motor havacılık otoritesinden yeni bir onay ister.

Listenin sonundaki T700 bu yolun örneğidir. Gerçek bir kutusu olmadığı için uygulamanın doğruluğu hakkında bir şey kanıtlamaz.

{{inputs design.engine}}

{{ui ui_derived}} bölümündeki sayılara yazamazsın. Onlar girdilerinden bulunur. Yine de oku: tork ya da oran beklediğinden çok uzaksa girdilerden biri yanlıştır.

### Hedef

Uygulama seçmezsen en hafif tasarımı arar. {{ui goalpage_panel}} bölümünde başka bir hedef seçebilirsin. Tasarımın en hafiften ne kadar ağır olabileceğini ve isteğe bağlı koşulları da orada yazarsın. Hedeflerin anlamı {{ref design_goals}} bölümündedir.

### Flat rating

Motorun gücü sıcak günde düşer. Uçak daha az güç istiyorsa kalkış gücünü bilerek kısabilirsin. Kısılan güç sıcak günde de tutulur ve dişliler daha küçük torka göre boyutlanır.

En üstteki şerit bunun mümkün olup olmadığını söyler. {{ui flat_apply}} düğmesi önerilen oranı alanına yazar. {{ui flat_what}} düğmesi dört sekmeli bir açıklama açar:

- {{ui flat_tab_what}} sekmesi kavramı anlatır.
- {{ui flat_tab_plot}} sekmesi gücün hava sıcaklığıyla nasıl düştüğünü çizer.
- {{ui flat_tab_examples}} sekmesi yayımlanmış motorlarla karşılaştırır.
- {{ui flat_tab_summary}} sekmesi senin motorunun sayılarını verir.

## Adım adım

1. Motorun kütüphanedeyse {{ui ui_example}} listesinden seç. Değilse tip sertifikasını aç ve ilk adımı onunla doldur.
2. Uçağın kalkışta istediği gücü ve en sıcak günü yaz. Sonra üstteki şeridi oku.
3. İkinci adımda pervaneyi seç ve uçuşun nasıl geçtiğini anlat.
4. Üçüncü adımda emniyet sınırlarını ve rulman ömrünü kontrol et. Başlangıç değerleri ilk deneme için uygundur.
5. Bir hedef seç ya da en hafif tasarımda bırak.
6. Adımların başında {{ui ui_step_ok}} yazmalıdır. {{ui ui_compute}} düğmesi ancak o zaman çalışır.
7. Düğmeye bas. Arama bitince {{tool design.result}} sayfası açılır.

{{shot design_engine_page}}

**Hazır sonuçlar.** Aynı girdileri bu bilgisayarda daha önce hesapladıysan sonuç hemen açılır. Kütüphanedeki motorların örnek tasarımları da uygulamayla hazır gelir. {{tool cad.mounts}} sayfasında bulduğun gövde ölçüleri de sonuçla birlikte saklanır. {{tool design.result}} sayfasının üstünde hesabın tarihini görürsün. {{ui stored_again}} düğmesi aynı hesabı baştan yapar.

**Değişen girdi.** Bir girdiyi değiştirip yeniden hesapladığında uygulama yalnız o girdiyi okuyan adımları yineler. {{param mission_h_m}} dişlilere dokunmaz, bu yüzden dişler yeniden aranmaz ve hesap daha kısa sürer. {{param P_TO_kW}} bütün dişlileri değiştirir, o hesap baştan yapılır. Sonuç iki durumda da baştan yapılan bir hesabınkiyle aynıdır.

## Sonucu okumak

Bu sayfanın kendi sonucu yoktur. İki yer sana girdilerin sağlam olup olmadığını söyler.

Birincisi adımın altındaki listedir. Birbiriyle çelişen girdiler orada kırmızı yazılır. Girdinin adına tıklarsan alanı bulunur ve işaretlenir. Çelişki, sayılardan birinin yanlış olduğunu ya da uçağın motordan fazlasını istediğini gösterir.

İkincisi aşağıdaki durum satırıdır. Bir girdiyi değiştirirsen eski sonuç geçersiz kalır ve satır bunu yazar. Öteki sayfalar da yeni hesaba kadar uyarır.

Bir alanın adının üstünde fareyi beklet. Değerin nereden geldiği, ne işe yaradığı ve hangi düzenlerin onu kullandığı görünür. Kaynağı olmayan bir değeri raporuna koymadan önce belgesini bul.

## Örnek

Örnek motorun kalkış gücü {{value study.in.P_TO_kW}}, çıkış devri {{value study.in.n_out_rpm}}. Pervane {{value study.in.n_prop_rpm}} ile döner. Uygulama bunlardan {{value study.in.i_total}} dişli oranını bulur.

Örnek yüklüyken pervane devrini biraz düşür. Oranın ve pervane milindeki torkun büyüdüğünü {{ui ui_derived}} bölümünde hemen görürsün. {{ui ui_compute}} düğmesine basınca kütlenin de arttığını görmen beklenir. Pervane devri bu yüzden tasarımın en önemli kararlarından biridir.

Denemeden sonra örneği yeniden yükle ya da {{ui ui_reset_blank}} düğmesine bas. Bu düğme bütün alanları açılıştaki haline döndürür.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Bir adım kilitli | Önceki adımda boş ya da çelişen bir alan vardır. | Önceki adımın altındaki listeyi oku. |
| Yazdığın sayı kabul edilmedi | İzin verilen aralığın dışındadır. | Aralığa bak ve birimini kontrol et. |
| Motorun listede yok | Kütüphaneye yalnız gereken sayıları kendi belgelerinde bulunan motorlar girer. Turbotech TP-R90 bu yüzden yok. Türbinin ve pervanenin devrini veren bir üretici belgesi bulunamadı. Bir dergide yazan devirlerle denendi. Uygulama o devirlerle geçerli bir tasarım bulamadı. | Motorunun sayılarını kendin gir. |
| Motorun uçağa yetmediği yazıyor | En sıcak günde güç, uçağın istediğinin altına düşer. | Şeritte adı geçen değerlerden birini değiştir ya da daha güçlü bir motor seç. |
| Hiçbir tasarım bulunamadı | Sınırlardan biri fazla dardır. | {{tool design.arch}} sayfasında her düzenin nedenini oku. |
| Örnek yüklenmeden önce soru çıktı | Kaydedilmemiş değişikliklerin vardır. | Önce projeyi kaydet. |

- Kataloglarda güç çoğu zaman beygir gücüyle yazar. Alanlar kilovat ister, bu yüzden sayıyı önce çevir.
- Mil gücü ile eşdeğer gücü karıştırma. Eşdeğer güç egzoz itkisini de içerir ve dişlilerden geçmez.
- Bir değeri bilmiyorsan başka bir motorunkini yazma. Boş bırakılan alan, yanlış doldurulandan iyidir.
