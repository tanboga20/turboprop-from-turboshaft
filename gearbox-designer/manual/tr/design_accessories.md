# {{tool design.accessories}}

## Ne işe yarar

Bir uçak motoru yalnız pervaneyi döndürmez. Yağ pompasını, jeneratörü, hidrolik pompayı ve pervane regülatörünü de döndürür. Bunlara aksesuar denir. Bu sayfada hangilerinin dişli kutusundan güç alacağını belirlersin.

Bu liste {{tool design.agb}} sayfasının girdisidir. Oradaki dişliler, buradaki devirlere ve torklara göre bulunur.

## Ne zaman kullanılır

- Aksesuar dişli kutusunu hesaplamadan önce kullan.
- Uçağın daha büyük bir jeneratör istediğinde ya da bir pompa eklendiğinde kullan.
- Aksesuarların dişli kutusundan ne kadar güç aldığını öğrenmek için kullan.

Motorun aksesuarları kendi dişli kutusundan dönüyorsa bu sayfada bir işin yoktur. O kutu motorla birlikte gelir. Böyle satırlar listede soluk durur ve seçilemez.

## Girdiler

Liste, motorun yayımlanmış değerleriyle açılır. Bir hücreye tıklayıp değeri değiştirebilirsin.

| Sütun | Ne yazarsın? | Nerede bulursun? |
| --- | --- | --- |
| {{ui accessorypage_col_use}} | Bu kutu döndürecekse işaretle. | Uçağın ve motorun düzeninden. |
| {{ui accessorypage_col_name}} | Aksesuarın adı. | |
| {{ui accessorypage_col_n_lo}}, {{ui accessorypage_col_n_hi}} | Aksesuarın çalıştığı devir aralığı. | Aksesuarın kataloğu. |
| {{ui accessorypage_col_T}} | Sürekli çalışırken istediği tork. | Katalog. Güç yazıyorsa torku güçten hesapla. |
| {{ui accessorypage_col_T_static}} | Milinin bir an için dayandığı en büyük tork. | Katalog ya da pedin standardı. |
| {{ui accessorypage_col_pad}} | Aksesuarın cıvatalandığı yüzeyin standart adı. | Katalogdaki bağlantı resmi. |
| {{ui accessorypage_col_side}} | Aksesuar kutunun önüne mi, arkasına mı takılsın? | Kaportanın içindeki boş yer. |
| {{ui accessorypage_col_D}}, {{ui accessorypage_col_L}} | Aksesuarın gövde ölçüleri. | Katalogdaki resim. |
| {{ui accessorypage_col_m}}, {{ui accessorypage_col_cg}} | Kütlesi ve ağırlık merkezinin pede uzaklığı. | Katalog. |

Bir değeri bilmiyorsan hücreyi boş bırak. Uygulama o kontrolü yapamadığını yazar. Uydurma bir değer ise yanlış bir sonucu doğru gösterir.

**{{ui accessorypage_add_kind}}.** Yeni bir aksesuarın türünü seçersin. Türü önemlidir, çünkü uygulama dönüş yönünü ve görevini buradan bilir.

**{{ui accessorypage_add_pad}}.** Yeni satır, seçtiğin pedin sınır değerleriyle dolar. Aksesuarın kendisi belli değilse bu iyi bir başlangıçtır. Pedin taşıyabildiği en büyük yükü almış olursun.

## Adım adım

1. {{tool design.engine}} sayfasında motoru seç ve tasarımı hesapla. Devir oranıyla verilen aksesuarların devri ancak o zaman bulunur.
2. Bu sayfayı aç. Üstteki satır, kutunun kaç aksesuar döndüreceğini ve bunların kaç kilovat aldığını yazar.
3. Dişli kutusunun döndürmeyeceği aksesuarların {{ui accessorypage_col_use}} kutusunu boşalt.
4. Eksik bir aksesuar varsa türünü ve pedini seç, {{ui accessorypage_add}} düğmesine bas. Yanlış eklediğin satıra tıkla ve {{ui accessorypage_remove}} düğmesiyle kaldır.
5. Bir satıra tıkla. Değerlerinin hangi belgeden geldiği altta yazar.
6. {{ui accessorypage_warnings}} bölümündeki her satırı oku. Yanında ne yapacağın yazar.
7. {{tool design.agb}} sayfasına geç ve kutuyu hesapla.

{{shot design_accessories_page}}

## Sonucu okumak

{{ui accessorypage_col_origin}} sütunu her satırın ne kadar güvenilir olduğunu söyler:

| Yazı | Anlamı |
| --- | --- |
| {{ui accessorypage_origin_published}} | Bir belgede bu motor için yazar. |
| {{ui accessorypage_origin_study}} | Bu örnek için seçildi. Kendi belgenle karşılaştır. |
| {{ui accessorypage_origin_standard}} | Aksesuarın değeri değil, pedin taşıyabildiği en büyük değerdir. |
| {{ui accessorypage_origin_calculated}} | Pompanın gücü yağlama hesabından bulunmuştur. |
| {{ui accessorypage_origin_user}} | Sen girdin. |
| {{ui accessorypage_origin_none}} | Değer yoktur. Aksesuar dişlilere katılmaz. |

Aksesuarların aldığı toplam güç, motorun gücünün yanında küçüktür. Önemli olan torkları değil, devirleridir. Çok hızlı ya da çok yavaş dönen bir aksesuar fazladan bir dişli çifti ister ve kutuyu ağırlaştırır.

## Örnek

Örnek dişli kutusunun motoru {{value study.in.P_TO_kW}} kalkış gücü verir. Kutuya, uçağın istediği yeni bir hidrolik pompa ekleyelim.

Pompanın kataloğu elinde yoksa listeden türünü ve standart bir ped seç. Satır pedin sınır değerleriyle dolar ve kaynağında {{ui accessorypage_origin_standard}} yazar. Katalog gelince torku ve devir aralığını gerçek değerlerle değiştir. Sonra kutuyu yeniden hesapla. Gerçek pompa çoğu zaman pedin sınırından az tork ister, kutu da hafifler.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Önce motorunu seç yazıyor | Girdilerde henüz bir motor seçilmemiştir. | {{tool design.engine}} sayfasında motorunu seç ve buraya dön. |
| Liste boş | Bu motorun aksesuarları yayımlanmamıştır. | Türünü ve pedini seçerek satırları kendin ekle. |
| Bir aksesuar dişlilere katılmadı | Devri ya da torku bilinmiyor. | Katalogdaki değerleri gir ya da standart bir ped seç. |
| Bir pedin yükü taşımadığı yazıyor | Tork, kütle ya da sarkma pedin sınırını aşar. | Uyarıda adı geçen daha büyük pedi seç. |
| Marş motoru için uyarı var | Pervane ve kompresör ayrı millerde dönüyorsa marş buradan yapılamaz. | O satırın {{ui accessorypage_col_use}} kutusunu boşalt. |
| Değerler başka bir motordan kalmış yazıyor | Motoru değiştirdin, liste eski kaldı. | {{ui accessorypage_restore}} düğmesine bas. |

- {{ui accessorypage_restore}} düğmesi yaptığın bütün değişiklikleri siler.
- Kendi elektrik motoruyla dönen bir pompa listede kalır ama dişlilere katılmaz.
