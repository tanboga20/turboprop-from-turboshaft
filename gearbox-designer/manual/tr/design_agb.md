# {{tool design.agb}}

## Ne işe yarar

Jeneratör, hidrolik pompa ve pervane regülatörü farklı devirlerde döner. Onları döndüren ayrı bir küçük kutu gerekir. Bu sayfa o kutuyu baştan tasarlar: dişlilerini, millerini, rulmanlarını ve gövdesini.

Kutu gücünü redüktörün bir milinden alır ve ona cıvatalanır. Kutunun kütlesi redüktörün kütlesine eklenir. Redüktör, sen {{ui agbpage_again}} düğmesine basmadıkça değişmez.

## Ne zaman kullanılır

- Redüktörü hesapladıktan ve {{tool design.accessories}} sayfasındaki listeyi tamamladıktan sonra kullan.
- Uçağa yeni bir aksesuar eklendiğinde kutunun ne kadar ağırlaşacağını görmek için kullan.
- Motor kaportasının içinde yer darsa kutuyu bir sınırın içinde tutmak için kullan.

Motorun aksesuarları kendi dişli kutusundan dönüyorsa bu sayfaya ihtiyacın yoktur.

## Girdiler

Bu sayfa redüktörün sonucunu ve aksesuar listesini kendisi alır. Üstteki seçimler isteğe bağlıdır.

**{{ui agbpage_takeoff}}.** Kutuyu redüktörün hangi milinin döndüreceği. {{ui agbpage_takeoff_auto}} seçeneğinde uygulama bütün uygun milleri dener. Uçakta belli bir mile yer ayrıldıysa o mili seç.

**{{ui agbpage_rotation}}.** Motorun çıkış milinin dönüş yönü, motora arkadan bakarak. Motorun tip sertifikasında yazar. Bazı aksesuarlar yalnız bir yönde çalışır. Seçenekler:

- {{ui agbpage_rotation_cw}}
- {{ui agbpage_rotation_ccw}}
- {{ui agbpage_rotation_none}}

**{{ui agbpage_tunnel}}.** Motorun ön yüzünün yarıçapı. Kutunun parçaları bu çemberin içine girmez. Motorun yerleşim resminden okunur.

**{{ui agbpage_radius}}.** Aksesuarların pervane ekseninden en çok ne kadar uzağa çıkabileceği. Kaportanın iç ölçüsünden gelir. Dar bir sınır kutuyu ağırlaştırır.

**{{ui agbpage_longer}}.** Uygulama daha çok yerleşim dener. İlk denemelerde boş bırak, son tasarımda işaretle.

## Adım adım

1. {{tool design.engine}} sayfasında tasarımı hesapla.
2. {{tool design.accessories}} sayfasında listeyi ve uyarıları gözden geçir.
3. Bu sayfada bildiğin seçimleri yap. Bilmediğin hücreyi boş bırak.
4. {{ui agbpage_run}} düğmesine bas. Hesap uzun sürerse {{ui agbpage_cancel}} düğmesiyle kesebilirsin.
5. En üstteki sonuç satırını oku. Kutu yeterli değilse nedeni ve yapılacak iş hemen altında yazar.
6. Resimlere bak. Biri kutuyu önden, öteki kesilmiş olarak gösterir.
7. {{ui agbpage_head_checks}} tablosunda uygun olmayan bir satır var mı, bak. Sonra en alttaki {{ui agbpage_head_warnings}} bölümünü oku.
8. Bir sayının nereden geldiğini merak edersen {{ui agbpage_head_steps}} bölümünde o adıma tıkla.
9. Kutu redüktörün yanında yer kaplıyorsa {{ui agbpage_again}} düğmesine bas. Uygulama redüktörü kutunun yerini hesaba katarak yeniden arar. Bu arama, daha önce boyutlandırdığın duvarları sıfırlar. O zaman {{ui ladder_compute}} düğmesi çıkar ve boyutlandırma sayfasını açar.
10. Kutudan vazgeçersen {{ui agbpage_remove}} düğmesine bas.

{{shot design_agb_page}}

## Sonucu okumak

Sonuç satırında kutunun kütlesi, dişli ve mil sayısı yazar. Altındaki cümleler kutunun ne kadar yer kapladığını ve redüktörün dışına taşıp taşmadığını söyler. En hafif kutu her zaman seçilmez. Çok yüksek bir kutu kaportayı büyütür. Bu yüzden uygulama biraz daha ağır ama yassı bir kutuyu seçebilir ve farkı yazar.

Alttaki tabloların her biri bir soruyu yanıtlar:

| Tablo | Yanıtladığı soru |
| --- | --- |
| {{ui agbpage_head_checks}} | Kutu yükünü, sıkışan bir aksesuarı ve uçuştaki sarsıntıyı taşıyor mu? |
| {{ui agbpage_head_accessories}} | Her aksesuar hangi devirde dönüyor ve hangi pede takılıyor? |
| {{ui agbpage_head_gears}} | Dişliler hangi ölçüde ve emniyetleri ne kadar? |
| {{ui agbpage_head_shafts}} | Millerin çapı, yorulma emniyeti ve rulman ömrü nedir? |
| {{ui agbpage_head_tried}} | Redüktörün öteki milleri neden seçilmedi? |
| {{ui agbpage_head_reducer}} | Bu kutu redüktöre ne kadar ek yük getiriyor? |

{{ui agbpage_col_n_asked}} ve {{ui agbpage_col_n}} sütunlarını karşılaştır. İkincisi, istenen aralığın içinde kalmalıdır.

{{ui agbpage_col_neck}} sütunu sigorta gibi çalışan ince yeri gösterir. Aksesuar sıkışırsa mil buradan kopar ve dişliler kurtulur. Bu yüzden boyun ne çok kalın ne çok ince olmalıdır.

## Örnek

Yukarıdaki resim, örnek redüktörün aksesuar dişli kutusunu gösterir. Motor kalkışta {{value study.in.P_TO_kW}} verir. Seçimlerin hepsi başlangıç değerindedir, yani mili uygulama seçmiştir.

{{ui agbpage_head_tried}} tablosuna bak. Her mil için kutunun kütlesi yazar. {{ui agbpage_takeoff}} listesinden ikinci en hafif olanı seç ve yeniden hesapla.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| {{ui agbpage_run}} düğmesi soluk | Redüktör hesaplanmamıştır ya da girdileri değişmiştir. | {{tool design.engine}} sayfasında yeniden hesapla. |
| Sonucun eski olduğu yazıyor | Redüktörü, listeyi ya da bir seçimi değiştirdin. | {{ui agbpage_run}} düğmesine bas. |
| Kutu bulunamadı | Yarıçap sınırı dardır ya da bir aksesuarın devri çok uçtadır. | Sınırı büyüt ya da {{ui agbpage_longer}} kutusunu işaretle. |
| Bir aksesuar listede var, dişlilerde yok | Devri ya da torku bilinmiyor. | {{tool design.accessories}} sayfasında değerini gir. |
| Dönüş yönü için uyarı var | Motorun yönü seçilmemiştir. | Tip sertifikasına bak ve {{ui agbpage_rotation}} listesinden seç. |

- Bu kutunun yağı ayrıca hesaplanır. {{tool calc.lube}} sayfasında {{ui page_from_design}} düğmesine bas ve listeden aksesuar dişli kutusunu seç.
- Uygulama bu kutunun parçalarının sıcaklığını hesaplamaz.
- Aksesuarların bağlantı ölçüleri standart pedlerden gelir. Seçtiğin aksesuarın kendi resmiyle karşılaştır.
