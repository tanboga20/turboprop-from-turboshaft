# {{tool design.fea}}

## Ne işe yarar

Uygulama dişli kutusunu standartların formülleriyle boyutlandırır. Bu formüller hızlıdır ama her parçanın gerçek biçimini görmez. Sonlu eleman analizi parçayı binlerce küçük parçaya böler ve gerilmeyi, eğilmeyi, titreşimi biçimin üzerinde hesaplar.

Bu sayfa bir dişli kutusunun bütün böyle analizlerini yan yana gösterir. Her kart tek soruyu yanıtlar ve sonucu düz bir cümleyle söyler.

## Ne zaman kullanılır

- Tasarımı seçtikten sonra, formüllerin bulduğu sonucu ikinci bir yöntemle sınamak için kullan.
- Gövdenin ve planet taşıyıcının yeterince sert olup olmadığını görmek için kullan.
- Raporunda resimli bir analiz göstermek istediğinde kullan.
- Kendi tasarımını kütüphanedeki motorların dişli kutularıyla karşılaştırmak için kullan.

Bir düzeni elemek için bu sayfayı bekleme. Hesaplar dakikalar sürer. Karşılaştırmayı {{tool design.arch}} sayfasında yap.

## Girdiler

Bu sayfada sayı girmezsin. İki seçim yaparsın.

**{{ui fea_engine}}.** Kitaplıktaki bir motoru ya da {{ui fea_engine_open}} satırını seç. Kitaplıktaki motorların sonuçları uygulamayla birlikte gelir ve hemen açılır.

**{{ui fea_layout}}.** Resimlerden birine tıkla. Her resimde düzenin kütlesi yazar. İşaretlerin anlamı:

- {{ui fea_layout_chosen}} yazan, en hafif geçerli tasarımı veren düzendir.
- {{ui fea_layout_compared}} yazan düzen bu motor için seçilemez. Yalnız fark görülsün diye durur.
- {{ui fea_layout_none}} yazan düzende hesaplanacak bir dişli kutusu yoktur.
- {{ui fea_layout_left}} yazan düzeni bir seçimin dışarıda bıraktı. Düzene tıkla. Sayfa hangi seçimi değiştireceğini yazar.

## Adım adım

1. Kendi tasarımın için önce {{tool design.engine}} sayfasında hesabı yap.
2. Bu sayfada motoru seç, sonra düzeni seç.
3. Kartların üstündeki özeti oku. Kaç analizin geçtiğini ve kaçında eksik olduğunu söyler.
4. Geçmeyen ya da eksik olan karta git. Sonucu hangi kontrolün belirlediği kartta yazar.
5. Kartta birkaç durum listeleniyorsa birine tıkla. Resim o duruma geçer.
6. Sonucu olmayan kartta hesabı başlat. Düğmede yaklaşık süre yazar. {{ui fea_stop}} düğmesi hesabı keser ama biten sonuçlar kalır.
7. Bütün sayıları görmek için {{ui fea_open}} düğmesine bas. Analizin kendi sayfası bu dişli kutusunun değerleriyle açılır.

{{shot design_fea_page}}

## Sonucu okumak

Beş analizin soruları farklıdır:

| Kart | Yanıtladığı soru | Ayrıntısı |
| --- | --- | --- |
| {{ui fea_name_toothfea}} | Dişin dibindeki gerilme formülün verdiği kadar mı? | {{ref advanced_toothfea}} |
| {{ui fea_name_carrierfea}} | Planetleri taşıyan parça eğilip dişleri bozuyor mu? | {{ref advanced_carrierfea}} |
| {{ui fea_name_housingfea}} | Gövde uçaktan gelen yükleri taşıyor mu? | {{ref advanced_housingfea}} |
| {{ui fea_name_housingtherm}} | Sıcaklık farkı gövdeyi ne kadar eğiyor? | {{ref advanced_housingtherm}} |
| {{ui fea_name_torsion}} | Motordan pervaneye kadar hat titreşime giriyor mu? | {{ref advanced_torsion}} |

Her kartta dört sonuçtan biri yazar:

| Sonuç | Anlamı | Ne yapmalısın? |
| --- | --- | --- |
| {{ui fea_state_pass}} | Belirleyici değer sınırının içindedir. | Sınıra ne kadar yaklaştığına bak. |
| {{ui fea_state_finding}} | Bir değer sınırını aşar. | Analizin sayfasını aç. Orada ne yapacağın yazar. |
| {{ui fea_state_not_evaluated}} | Bir kontrol için bilgi yetmemiştir. | Kartta nedeni oku ve eksik değeri bul. |
| {{ui fea_state_no_values}} | Motorun gereken verisi yayımlanmamıştır. | Değerleri biliyorsan analizin sayfasında gir. |

Sınırı aşan bir sonuç hesabın bozuk olduğunu göstermez. Tasarımın o noktada düzeltilmesi gerektiğini söyler. Bu bilgiyi raporunda gizleme.

## Örnek

{{ui fea_engine}} listesinden kütüphanedeki bir motoru seç. Sonuçlar hazır olduğu için kartlar hemen dolar. Yukarıdaki resim böyle bir sayfadır.

Şimdi {{ui fea_layout}} resimlerinden başka birine tıkla. Aynı motor için aynı sorular bu kez öteki dişli kutusunda yanıtlanır. Kartlarda sınırın ne kadarının kullanıldığını karşılaştır. Hafif bir düzenin gövdesi ya da taşıyıcısı daha çok eğilebilir. Düzen kararını verirken kütlenin yanına bunu da yaz.

## Sınırlar ve sık sorunlar

- Bazı analizler MATLAB'in bir eklentisini ister. Eklenti yoksa kartta adı yazar. Uygulamayla gelen sonuçları yine görürsün.
- Girdileri değiştirirsen kartlar son hesaplanan tasarımı gösterir. Önce tasarımı yeniden hesapla, sonra analizleri.
- Planet kademesi olmayan düzende taşıyıcı da yoktur. O kartın boş olması bir eksik değildir.
- Kartın birinde {{ui fea_state_not_evaluated}} yazıyorsa o analizin geçtiğini söyleme. Eksik kontrolü tamamla ya da raporunda belirt.
- Analizler ön tasarım içindir. Parçayı üretmeden önce gerçek resmiyle bir uzman yeniden yapmalıdır.
