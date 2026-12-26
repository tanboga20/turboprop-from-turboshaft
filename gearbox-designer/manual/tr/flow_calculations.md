# Tasarımı ayrıntılı hesaplamak

Uygulama düzeni ararken her parçayı sade bir yöntemle kontrol eder. Bu aşamada aynı parçaları daha ayrıntılı yöntemlerle tek tek incelersin. Amacın, seçilen tasarımın zayıf yerini bulmaktır.

## Bir hesap sayfası nasıl kullanılır?

{{shot flow_calculations_page}}

1. Sayfayı aç ve {{ui page_from_design}} düğmesine (1) bas. Tasarımın ölçüleri ve yükleri alanlara gelir.
2. Tasarımda aynı parçadan birkaç tane varsa hangisini istediğini listeden seç. Örneğin her mil ayrı bir satırdır.
3. {{ui page_compute}} düğmesine (2) bas.
4. Önce ana sonuca (3), sonra uyarılara bak.

> Not: Değerler tasarımdan hesap sayfasına gelir, ama geri gitmez. Bir hesap sayfasında denediğin değer tasarımı değiştirmez. Beğendiğin değişikliği {{tool design.engine}} sayfasında yapıp yeniden hesaplaman gerekir.

## Hangi sırayla?

Sıranın bir nedeni vardır: Her adım bir sonrakinin yükünü ya da sıcaklığını belirler.

| Sıra | Sayfalar | Neden bu sırada? |
| --: | --- | --- |
| 1 | {{tool calc.gearpair}}, {{tool calc.planetary}} | Kutunun boyunu dişler belirler. |
| 2 | {{tool calc.bearing}}, {{tool calc.plainbearing}} | Dişlerin itme kuvveti yataklara gelir. |
| 3 | {{tool calc.shaft}}, {{tool calc.shafthub}} | Mil, yatakların arasında eğilir ve torku taşır. |
| 4 | {{tool calc.efficiency}}, {{tool calc.lube}}, {{tool calc.thermal}}, {{tool calc.film}} | Kayıplar ısıya döner. Isıyı yağ taşır. Sıcaklık boşlukları ve yağın kalınlığını değiştirir. |
| 5 | {{tool calc.bolt}} | Flanş, pervanenin bütün yükünü taşır. |
| 6 | {{tool calc.fits}}, {{tool calc.gdt}}, {{tool calc.stack}} | Ölçüler belli olunca toleranslar seçilir. |
| 7 | {{tool calc.noise}} | Tasarım bitince ne kadar ses çıkaracağı tahmin edilir. |
| 8 | {{tool calc.special}} | Olağan yükleri taşıyan bir kutunun arıza ve aşırı yükte ne yapacağına bakılır. |

Pervanen daha belli değilse işe {{tool calc.blade}} sayfasından başla. O sayfa çapı, devri ve pal sayısını denemene yarar.

### 1. Dişler

Her diş iki yoldan bozulabilir. Yüzeyinden küçük parçalar kopabilir (çukurlaşma) ya da diş dibinden kırılabilir. Her ikisinin emniyet katsayısına ayrı bak. Çukurlaşma yavaş ilerler ve belirti verir. Kırılma birden olur, bu yüzden onun sınırı daha yüksektir.

### 2. Yataklar

{{tool calc.bearing}} sayfası istenen ömre yeten en hafif rulmanı kataloglardan seçer. Bu seçim CAD sayfalarına da geçer. Seçilmeyen bir rulmanın ölçüleri kaba bir tahminde kalır.

### 3. Miller

Milin üç sınavı vardır:

- En büyük yükte kalıcı olarak eğilmemelidir.
- Her turda yön değiştiren yük onu zamanla çatlatmamalıdır (yorulma).
- Çalışma devri kritik devirden uzak olmalıdır. Kritik devirde mil kendi titreşimiyle rezonansa girer.

### 4. Isı ve yağ

Dişli kutusuna giren gücün küçük bir bölümü ısıya döner. {{tool calc.efficiency}} bu ısıyı bulur, {{tool calc.lube}} onu taşıyacak yağı ve soğutucuyu boyutlandırır. {{tool calc.thermal}} ise ısınan parçaların genleşmesine bakar. Rulmanın ve dişlerin boşluğu sıcakken de kalmalıdır.

{{tool calc.film}} sayfası yağın dişleri birbirinden ayırıp ayırmadığını söyler. Yağ yetmezse dişler bir an birbirine kaynayıp kopabilir. Buna yenme denir.

### 5 ve 6. Cıvatalar ve toleranslar

Cıvatanın sıkma torku montajda kullanılacak sayıdır. Toleranslar da atölyeye gidecek sayılardır. Bu yüzden ikisini tasarım artık değişmeyecekken hesapla.

## Daha ayrıntılı inceleme

{{ui group_advanced}} grubundaki sayfalar daha uzun sürer. Onları her denemede değil, tasarım oturduğunda kullan:

| Sayfa | Ne zaman gerekir? |
| --- | --- |
| {{tool advanced.toothfea}} | Diş dibinin emniyeti sınıra yakınsa. |
| {{tool advanced.carrierfea}} | Planet taşıyıcısının eğilip dişleri kaydırdığından kuşkulanıyorsan. |
| {{tool advanced.housingfea}} | Gövdenin yük altında ne kadar esnediğini bilmen gerekiyorsa. |
| {{tool advanced.housingtherm}} | Gövde ısınınca yatak yuvalarının yerini merak ediyorsan. |
| {{tool advanced.torsion}} | Pervane, miller ve motor birlikte titreşebilir mi diye soruyorsan. |

FEA bu sayfalarda parçayı küçük elemanlara bölen hesaptır. Bazı sayfalar için bir ek ürün gerekir. {{ref start_install}} bölümü bunları listeler.

## Vereceğin kararlar

| Ne gördün? | Ne yapabilirsin? |
| --- | --- |
| Diş yüzeyinin emniyeti yetersiz | {{param SH_min}} sınırını yükselt ya da daha dayanıklı bir çelik seç. Uygulama daha büyük dişler bulur. |
| Rulman ömrü yetersiz | Listeden daha büyük bir rulman seç. Yer yoksa düzeni gözden geçir. |
| Kritik devir çalışma devrine yakın | {{param span_prop_mm}} değerini küçült ya da mili {{tool cad.partedit}} sayfasında kalınlaştır. |
| Yağ çok ısınıyor | Yağ debisini ya da soğutucuyu büyüt. |
| Sıcakken boşluk kalmıyor | Daha geniş boşluklu bir rulman sınıfı seç. |

Bir sınırı yalnız kontrol geçsin diye gevşetme. Önce sınırın kaynağını oku. O kaynağın koşulu senin tasarımında yoksa gerekçeni yaz.

## Devam etmeden önce

- Her sayfada ana sonuç yeşil olmalı ya da neden yeşil olmadığını bilmelisin.
- {{ui page_state_not_evaluated}} yazan her kontrolün eksik verisini not etmelisin.
- Rulmanların hepsi seçilmiş olmalıdır.
- Bir hesap tasarımı değiştirmeni gerektirdiyse ikinci aşamaya dön ve yeniden hesapla.

## Sonraki aşamaya ne geçer?

CAD sayfaları ölçüleri tasarımdan, rulmanları seçtiğin satırlardan alır. Montaj aşamaları ise geçmelerin ve cıvataların hesabını kullanır. Sonraki bölüm: {{ref flow_cad}}.
