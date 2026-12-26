# {{tool cad.numbering}}

## Ne işe yarar

Her parçanın bir numarası vardır. Bu sayfada numaraların nasıl görüneceğini sen belirlersin.

Numara parça listesinde, teknik resimde ve üretim belgelerinde geçer. CATIA dosyasının adı da ondan gelir. Böylece elindeki bir dosyanın hangi parçaya ait olduğu hemen anlaşılır.

## Ne zaman kullanılır

Parçaları CATIA’da kurmadan önce kullan. Numarayı sonradan değiştirirsen eski işin dosyaları eski adlarıyla kalır. Yeni liste ile eski dosyalar o zaman birbirini tutmaz.

Kendi düzenin yoksa bu sayfayı atlayabilirsin. Uygulamanın başlangıç şablonu her parçaya ayrı bir numara verir.

## Girdiler

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui cadpages_num_project}} | Projenin kısa adıdır. Numaranın başında durur. |
| {{ui cadpages_num_template}} | Numaranın kalıbıdır. Simgelerin yerine her parçanın kendi değeri gelir. |
| {{ui cadpages_num_reset}} | Şablonu ve proje adını başlangıç değerlerine döndürür. |
| `<proje>` | Bu düğme proje adının simgesini şablonun sonuna ekler. |
| `<grup>` | Bu düğme parça grubunun simgesini ekler. |
| `<sıra>` | Bu düğme sıra numarasının simgesini ekler. Bu simge şablonda bulunmalıdır. |
| {{ui cadpages_num_col_part_no}} | Şablonun bu parçaya verdiği numaradır. |
| {{ui cadpages_num_col_name}} | Parçanın adıdır. |
| {{ui cadpages_num_col_group}} | Parçanın ait olduğu gruptur. |
| {{ui cadpages_num_col_file}} | Parçanın CATIA’daki dosya adıdır. |

{{shot cad_numbering_page}}

## Adım adım

1. {{ui cadpages_num_project}} alanına (1) projenin kısa adını yaz.
2. {{ui cadpages_num_template}} alanına (2) istediğin kalıbı yaz. Bir simgeyi eklemek için onun düğmesine de basabilirsin.
3. Kalın yazılı örneği oku. İlk parçanın numarası ve dosya adı orada görünür.
4. Bir uyarı çıkarsa satırındaki öneriyi uygula. Hatalı bir şablonu uygulama kullanmaz.
5. Tabloda birkaç numaraya bak. Sonra {{tool cad.parts}} sayfasına geç.

## Sonucu okumak

Şablondaki üç simge şu bilgileri taşır:

| Simge | Yerine ne gelir? |
| --- | --- |
| `<proje>` | Yazdığın proje adı. |
| `<grup>` | İki basamaklı grup numarası. 01 birinci kademeyi, 02 ikinci kademeyi, 03 milleri, 04 gövdeyi, 09 satın alınan parçaları gösterir. |
| `<sıra>` | Parçanın listedeki sırası, üç basamakla yazılır. |

Basamak sayısını simgenin içine yazabilirsin. Örneğin `<sıra:4>` sırayı dört basamakla yazar.

Şablona yazdığın diğer harfler olduğu gibi kalır. CATIA dosya adında Türkçe harf kabul etmez. Bu yüzden dosya adında ş yerine s, ı yerine i görürsün.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Proje adına `CT7` yaz. Şablona `<proje>-<grup>-<sıra:4>` yaz.

Numaralar şimdi `CT7-` ile başlar ve dört basamaklı bir sırayla biter. Ortadaki iki basamak grubu söyler. Şablondan `<sıra:4>` simgesini silersen sayfa seni uyarır. O zaman aynı gruptaki parçalar aynı numarayı alır.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Şablon kabul edilmiyor | İçinde sıra simgesi yoktur ya da bir simge yanlış yazılmıştır. | `<sıra>` düğmesine bas ve yanlış simgeyi sil. |
| Bir karakter kabul edilmiyor | Windows bu karaktere dosya adında izin vermez. | Yerine kısa çizgi yaz. |
| Dosya adı uzun uyarısı | Klasör yolu ile dosya adı birlikte Windows’un sınırını aşabilir. | Proje adını kısalt. |

- Tasarım değişirse parça sayısı da değişebilir. O zaman aynı parça başka bir sıra numarası alabilir.
- Numara bir revizyon bilgisi taşımaz. Resmin revizyonunu {{tool cad.drawings}} sayfasında yazarsın.
