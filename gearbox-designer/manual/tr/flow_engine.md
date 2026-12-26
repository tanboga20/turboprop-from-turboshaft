# Motordan girdilere

Bu bölüm tasarımın ilk aşamasını anlatır. Motorun ve uçağın verilerini toplar, dişli kutusundan ne istediğini sayılarla söylersin. Sonraki her hesap bu sayılara dayanır. Buradaki bir yanlış, sonunda bütün kutuyu yanlış yapar.

## Bütün yol

| Aşama | Ne verirsin? | Ne alırsın? |
| --- | --- | --- |
| 1. Girdiler | Motor, pervane, görev, sınırlar | Çelişkisiz bir iş tanımı |
| 2. Düzen | Bir karar: hangi düzen? | Diş sayıları, ölçüler ve kütle |
| 3. Ayrıntılı hesaplar | Tasarım | Mil, rulman, yağ ve cıvata için sonuçlar |
| 4. CAD | Tasarım ve kendi değişikliklerin | Parçalar, montaj, parça listesi |
| 5. Üretim ve bakım | Atölyenin bilgileri | Rota, muayene, maliyet, bakım planı |
| 6. Raporlar | Bitmiş tasarım | Dosyalar |

Yol çoğu zaman düz gitmez. Bir sonuç yetersiz çıkarsa geri döner, bir girdiyi değiştirir ve yeniden hesaplarsın. Bu bir hata değildir, tasarım böyle ilerler.

## Hangi sayfalar?

Bu aşamanın iki sayfası vardır: {{tool design.engine}} ve {{tool design.accessories}}.

{{shot flow_engine_inputs}}

## Hangi sırayla?

### 1. Motoru tanıt

Motorun kütüphanedeyse onu {{ui ui_example}} listesinden seç. Değilse motorun tip sertifikasını (TCDS) bul. Bu belgeyi havacılık otoritesi yayımlar ve motorun izin verilen sınırlarını yazar.

Motor için en az üç sayı gerekir: {{param P_TO_kW}}, {{param P_MC_kW}} ve {{param n_out_rpm}}. {{param T_lim_Nm}} varsa onu da yaz. Uygulama bu sayılardan dişlilerin taşıyacağı torku bulur.

### 2. Uçağın istediğini yaz

{{param P_req_kW}} ile {{param dT_hot_C}} birlikte anlam taşır. Sıcak havada motor daha az güç verir. Uygulama motorun en sıcak günde yetip yetmediğini kontrol eder.

Motorun gücü fazlaysa onu bilerek kısabilirsin. Buna flat rating denir. Motor bu düşük gücü sıcak günde de verebilir. Dişli kutusu da daha küçük bir torka göre tasarlanır.

### 3. Pervaneyi seç

Pervane devri dişli oranını belirler. Bu yüzden tasarımın en etkili sayılarından biridir:

- Devir düşerse oran ve tork büyür. Kutu ağırlaşır.
- Devir yükselirse pal uçları ses hızına yaklaşır. Pervanenin verimi düşer, gürültüsü artar.

Uygulama izin verilen en yüksek devri {{param M_tip_max}} değerinden bulur. Pervanenin belgesinde bir anma devri varsa onu kullan.

### 4. Görevi anlat

Rulmanın ömrü, ne kadar süre hangi torkla çalıştığına bağlıdır. Uçuşun adımlarını biliyorsan süre ve tork paylarını tek tek gir. Bilmiyorsan {{ui choice_mission_mode_continuous}} seçeneğini kullan. Bu seçenek çoğu görevden ağırdır, bu yüzden güvenli taraftadır.

### 5. Sınırları koy

{{param SH_min}} ve {{param SF_min}} dişlerin ne kadar güvenli olacağını söyler. Daha yüksek bir sınır daha ağır bir kutu demektir. {{param L10_req_h}} rulmanlar için aynı işi görür. L10, aynı rulmanların %90’ının ulaştığı ömürdür.

### 6. Aksesuarları seç

Motorun yağ pompası, jeneratörü ve regülatörü de bir yerden dönme alır. {{tool design.accessories}} sayfasında dişli kutusunun hangilerini çevireceğini seç. Motorun kendi kutusunun çevirdiği aksesuarlar kapalı kalır, nedeni yanlarında yazar.

## Vereceğin kararlar

| Karar | Neye bakarsın? | Seçimin neyi değiştirir? |
| --- | --- | --- |
| Pervane devri | Pervanenin belgesi, uç Mach sınırı | Oran, tork ve kütle |
| Gücü kısmak | Uçağın istediği güç, en sıcak gün | Tork ve kütle |
| Pervane ekseninin yeri | Uçağın burnundaki ya da kanadındaki yer | Denenen düzenler |
| Rulman ömrü | Bakım aralığı için hedefin | Rulmanların boyu |
| Dişli çeliği ve kalitesi | Atölyenin üretebildiği kalite | Dişlerin boyu ve maliyet |

Bir değeri bilmiyorsan uydurma. Alanı boş bırakabiliyorsan boş bırak. Uygulama o zaman ya kendi varsayımını yazar ya da ilgili kontrolü {{ui page_state_not_evaluated}} olarak bırakır. İkisi de bilinmeyen bir sayıdan daha dürüsttür.

## Devam etmeden önce

- Üç adımın da durumu {{ui ui_step_ok}} olmalıdır.
- Kırmızı bir çelişki kalmamalıdır. Kalırsa uygulama hangi değerin hangi sınıra gelmesi gerektiğini yazar.
- Her değerin kaynağını biliyor olmalısın: bir belge mi, senin kararın mı, bir varsayım mı?
- {{param P_req_kW}} boşsa motorun yetip yetmediği kontrol edilmemiştir. Bunu bilerek devam et.

## Sonraki aşamaya ne geçer?

{{ui ui_compute}} düğmesine bastığında uygulama bu girdilerin bir kopyasıyla çalışır. Sonradan bir girdiyi değiştirirsen eldeki sonuç eskir. Sonucu gösteren sayfalar bunu söyler ve eski sonuçla dosya yazmaz. Yeniden hesapladığında her şey güncellenir.

Uygulama en hafif tasarımı arar. Başka bir hedefin varsa hesaptan sonra {{tool design.goals}} sayfasını aç.

Bir sonraki bölüm: {{ref flow_architecture}}.
