# {{tool reports.project}}

## Ne işe yarar

Bu sayfa çalışmanı tek bir dosyaya kaydeder. Dosyayı açtığında kaldığın yerden sürdürürsün. Aynı dosyayı başka bir bilgisayarda da açabilirsin.

## Ne zaman kullanılır

İlk hesaptan sonra kaydet. Sonra her önemli değişiklikte yeniden kaydet. Yeni bir motora geçmeden önce eski projeyi mutlaka kaydet, çünkü örnek seçmek girdileri değiştirir.

## Girdiler

Bu sayfanın sayısal girdisi yoktur. Üstte dosyanın yeri ve durumu yazar.

| Düğme | Ne yapar? |
| --- | --- |
| {{ui project_new}} | Boş bir proje başlatır. Bütün girdiler başlangıç değerine döner, sonuçlar silinir. |
| {{ui project_open}} | Kayıtlı bir projeyi açar. |
| {{ui project_save}} | Projeyi dosyasına yazar. Dosyası yoksa nereye kaydedileceğini sorar. |
| {{ui project_save_as}} | Projeyi başka bir adla kaydeder. Bundan sonra yeni dosyayla çalışırsın. |

{{shot reports_project_page}}

## Adım adım

### Kaydetmek

1. {{ui project_save}} düğmesine (1) bas.
2. İlk kayıtta bir klasör ve bir ad seç. Dosyanın adı `.rgbproj.json` ile biter.
3. {{ui project_state_label}} satırında projenin kaydedildiğini gör.

### Açmak

1. {{ui project_open}} düğmesine (2) bas ve dosyayı seç.
2. Tasarımın yeniden hesaplanmasını bekle.
3. Durum çubuğunda bir not varsa oku. Not, dosyadaki hangi değerin alınamadığını söyler.

### Bir tasarımın iki hâlini saklamak

Bir değişikliği denemeden önce {{ui project_save_as}} düğmesiyle projeyi yeni bir adla kaydet. Eski dosya olduğu gibi kalır. Deneme iyi çıkmazsa eski dosyayı açarsın.

## Sonucu okumak

Dosyada şunlar saklanır:

- Tasarımın bütün girdileri ve her birinin kaynağı.
- Hesap, CAD ve üretim sayfalarına girdiğin değerler.
- En son açık olan sayfa.

Dosya sonuçları saklamaz. Uygulama dosyayı açınca onları aynı girdilerle yeniden hesaplar. Aynı hesap bu bilgisayarda hazırsa onu açar. Bu yüzden gördüğün sonuç her zaman elindeki sürümün hesabıdır. Uygulamanın yeni bir sürümü aynı girdilerle biraz farklı bir sonuç verebilir. Eski sonucu olduğu gibi saklamak istiyorsan raporu PDF olarak al.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve projeyi kaydet. Uygulamayı kapat, yeniden aç ve projeyi aç. Hesap bitince kütle yine {{value ct7.mass}} olmalıdır.

## Sınırlar ve sık sorunlar

Kaydedilmemiş bir değişikliğin varken projeden çıkarsan uygulama sorar:

| Seçenek | Ne olur? |
| --- | --- |
| {{ui project_choice_save}} | Önce kaydeder, sonra devam eder. |
| {{ui project_choice_discard}} | Değişiklikleri bırakır ve devam eder. |
| {{ui project_choice_cancel}} | Hiçbir şey değişmez, yaptığın işte kalırsın. |

Uygulama çalışırken dakikada bir kurtarma kopyası yazar. Uygulama beklenmedik biçimde kapanırsa bir sonraki açılışta bu kopya için sorar:

| Seçenek | Ne olur? |
| --- | --- |
| {{ui project_choice_recover}} | Kopya açılır. Onu kaydetmeyi unutma. |
| {{ui project_choice_delete}} | Kopya silinir. |
| {{ui project_choice_later}} | Kopya kalır, uygulama bir sonraki açılışta yeniden sorar. |

- Uygulamanın daha yeni bir sürümüyle yazılmış bir proje açılmaz. Önce uygulamayı güncelle.
- Dosya bir metin dosyasıdır ve elle değiştirilebilir. Bunu yapma, çünkü bozuk bir dosya açılmaz.
