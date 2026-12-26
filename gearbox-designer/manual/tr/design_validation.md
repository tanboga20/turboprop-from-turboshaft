# {{tool design.validation}}

## Ne işe yarar

Bu sayfa “bu uygulamaya ne kadar güvenebilirim?” sorusunu yanıtlar. Uygulamanın bulduğu değerleri gerçek dişli kutularının yayımlanmış değerleriyle yan yana koyar.

Bir hesap hatasız yapılmış olabilir ama gerçeği yine de yanlış anlatabilir. Bunu anlamanın tek yolu, sonucu bilinen bir dişli kutusunu yeniden hesaplamaktır.

## Ne zaman kullanılır

- Sonucunu bir rapora yazmadan önce kullan. Hangi değerin gerçekle karşılaştırıldığını bilmelisin.
- Seçilen düzenin adının yanında {{ui arch_label_experimental}} yazıyorsa kullan. Nedenini burada okursun.
- Biri sana sonucun dayanağını sorduğunda kullan.

Karşılaştırmaların nasıl yapıldığını ve ne çıktığını {{ref method_validation}} bölümü ayrıntısıyla anlatır. Bu bölüm sayfayı nasıl okuyacağını gösterir.

## Girdiler

Tek bir seçim vardır. {{ui design_val_filter}} listesinden bir dişli kutusu seçersen tablolarda yalnız onun satırları kalır. {{ui design_val_all}} seçiliyken bütün satırları görürsün.

Bu satırlar kayıtlı sonuçlardır. Senin tasarımın burada karşılaştırılmaz ve girdilerin tabloyu değiştirmez.

## Adım adım

1. Önce {{ui design_val_labels_title}} tablosuna bak. Tasarımının düzenini bul ve {{ui design_val_col_label}} sütununu oku.
2. {{ui design_val_col_basis}} sütunu bu yazının nedenini söyler.
3. {{ui design_val_filter}} listesinden o düzendeki dişli kutusunu seç.
4. {{ui design_val_summary_title}} tablosunda {{ui design_val_col_worst}} sütununu izin verilen farkla karşılaştır.
5. Bir farkın nereden geldiğini merak edersen {{ui design_val_rows_title}} tablosuna in. {{ui design_val_col_source}} sütunu belgeyi ve sayfasını yazar.

{{shot design_validation_page}}

## Sonucu okumak

Tabloların sütunları şunları söyler:

| Sütun | Ne yazar? |
| --- | --- |
| {{ui design_val_col_arch}} | Satırın hangi düzene ait olduğu. |
| {{ui design_val_col_run}} | Uygulamanın o dişli kutusunu hangi koşullarla hesapladığı. |
| {{ui design_val_col_stage}} | Değerin hangi kademeye ait olduğu. |
| {{ui design_val_col_quantity}} | Neyin karşılaştırıldığı, örneğin hız oranı ya da kütle. |
| {{ui design_val_col_published}} | Belgede yazan değer. |
| {{ui design_val_col_app}} | Uygulamanın bulduğu değer. |
| {{ui design_val_col_unit}} | İki değerin birimi. |
| {{ui design_val_col_deviation}} | İki değer arasındaki fark. Eksi işaret, uygulamanın daha küçük bulduğunu gösterir. |
| {{ui design_val_col_count}} | Özet satırının kaç değeri topladığı. |
| {{ui design_val_col_passed}} | Bu değerlerden kaçının izin verilen farkın içinde kaldığı. |

{{ui design_val_col_band}} sütununda dört farklı yazı görebilirsin:

| Yazı | Anlamı |
| --- | --- |
| Bir yüzde | Fark bu yüzdeyi aşmamalıdır. |
| {{ui design_val_band_exact}} | Sayı yayımlananla aynı olmalıdır. Güç yolu sayısı böyledir. |
| {{ui design_val_band_bound}} | Yayımlanan değer yalnız bir üst sınırdır. Onun altında kalmak bir değeri doğrulamaz. |
| {{ui design_val_band_none}} | Satır bilgi içindir. Düzenin durumunu değiştirmez. |

{{ui arch_label_validated}} yazısını doğru anla. Hesaba gerçek kutunun planet sayısı verildi ve kademe oranları tuttu demektir. Kütlenin ya da ömrün doğrulandığı anlamına gelmez.

{{ui arch_label_experimental}} yazısı da “yanlış” demek değildir. Karşılaştıracak yeterli veri yoktur ya da karşılaştırma tutmamıştır. Böyle bir tasarımda aynı işi başka bir programla da hesapla.

Bu tabloların altındaki bölümler tek bir hesabı sınar:

| Bölüm | Neyle karşılaştırılır? |
| --- | --- |
| {{ui design_val_heat_title}} | Bir helikopterin dişli kutusunda ölçülen sıcaklıklarla. |
| {{ui design_val_scuff_title}} | Yenmeye uğrayıp uğramadığı bilinen dişlilerle. |

Sıcaklık tablosunda {{ui design_val_heat_finding}} yazan bir parça, hesabın orada zayıf olduğunu gösterir. Hemen altındaki tablo bu farkın hangi sonucu sertleştirdiğini, hangisini yumuşattığını yazar.

En alttaki iki bölüm dişlerin kendisiyle ilgilidir. Biri mikro çukurlaşmayı, öteki sert tabakanın altından kırılmayı kontrol eder.

## Örnek

Örnek dişli kutusunun girdilerinde M1 düzeni seçilidir. T56-A-1 de aynı düzendedir. {{ui design_val_filter}} listesinden onu seç ve kademe oranlarının satırlarına bak. Hesaba gerçek kutunun planet sayısı verildi, yani {{value t56real.select.N}}. Uygulama birinci kademe için {{value t56real.select.u_1}}, ikinci kademe için {{value t56real.select.i_2}} oranını bulur. Planet sayısını serbest bırakırsan onu da uygulama seçer.

Bunları yayımlanan değerlerle karşılaştırınca uygulamanın bu düzende oranı nasıl paylaştırdığını sınamış olursun. Kendi tasarımının kütlesi için ise burada bir dayanak bulamazsın.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Tablo boş, bir dosya adı yazıyor | Uygulamanın bir veri dosyası eksiktir. | Uygulamayı yeniden kur ya da klasörünü eksiksiz kopyala. |
| Bir satırda {{ui design_val_band_design}} yazıyor | O hesap uygun bir tasarım bulamamıştır. | Satırın kaynağını ve düzenin dayanağını oku. |
| Aradığın motor listede yok | Dişli kutusunun verisi yayımlanmamıştır. | Aynı düzendeki örneğe bak. |

- Yayımlanmış veri azdır. Üreticiler dişli kutularının ölçülerini çoğu zaman paylaşmaz.
- Bu sayfa bir sertifika yerine geçmez. Gerçek bir dişli kutusunun güvenliği deneylerle gösterilir.
