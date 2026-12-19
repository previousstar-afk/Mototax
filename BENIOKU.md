# MotoCall · 1. adım (tüm ekranlar)

Bu klasör MotoCall uygulamasının kodu. Tek kod hem **Android** hem **iPhone** için çalışır (Flutter).

Bu adımda 10 ekranın hepsi tasarımdaki gibi çalışır, ama **örnek verilerle**:

| Çalışıyor | 2. adımda gelecek |
|---|---|
| Tüm ekranlar ve aralarındaki geçişler | İki telefon arasında gerçek sesli konuşma |
| Konvoy kur, davet kodu kopyalama, konvoya katıl | Gerçek konvoy, gerçek kullanıcılar (sunucu) |
| Rota belirleme, durak ekleme, rota seçenekleri | Gerçek harita ve sesli yol tarifi |
| Sustur, müzik sesi −/+, konuşma öncelikli | Spotify ile ortak müzik |
| **Mola** uyarısı: sesli, 5 sn sonra kapanır | Uyarıların ekipteki herkese gitmesi |
| **Acil** (2 sn basılı tut): siren, 15 sn, sonra kırmızı şerit | Acil durumda konum ve telefon numarası |
| 112'yi arama, uygulama simgesi, MotoCall adı | |

Mola ve acil ekranları şimdilik **senin telefonunda önizleme** olarak açılıyor ("ekibin göreceği ekran" yazıyor).

---

## 1. Bilgisayarı hazırla (bir kere yapılır)

1. **Flutter**'ı kur: <https://docs.flutter.dev/get-started/install/windows> sayfasında "Android" yolunu seç ve adımları takip et.
2. **Android Studio**'yu kur (Flutter sayfası da bunu söyler). İlk açılışta Android SDK'yı indirmesine izin ver.
3. Komut isteminde (`cmd`) şunu yaz:
   ```
   flutter doctor
   ```
   "Flutter" ve "Android toolchain" satırlarının yanında ✓ görmelisin. Lisans uyarısı çıkarsa `flutter doctor --android-licenses` yazıp hepsine `y` de.

## 2. Projeyi kur

1. Bu zip'i bir klasöre çıkar (örnek: `C:\MotoCall`). **Yolda Türkçe karakter ve boşluk olmasın.**
2. `kur.bat` dosyasına çift tıkla. Android ve iPhone dosyalarını oluşturur, gerekli paketleri indirir, uygulama simgesini ve adını ayarlar. Birkaç dakika sürebilir.

## 3. Telefonunda dene (Android)

1. Telefonda **Ayarlar → Telefon hakkında → Yapım numarası**'na 7 kere dokun (geliştirici seçenekleri açılır).
2. **Ayarlar → Geliştirici seçenekleri → USB hata ayıklama**'yı aç.
3. Telefonu USB ile bilgisayara bağla, telefonda çıkan izni onayla.
4. `calistir.bat`'a çift tıkla. MotoCall telefonda açılır.

## 4. Arkadaşlarına gönder (Android)

`apk-yap.bat`'a çift tıkla. Bitince açılan klasördeki **app-release.apk** dosyasını WhatsApp ile gönderebilirsin. Arkadaşın yüklerken "bilinmeyen kaynaklara izin ver" demesi gerekir.

## 5. iPhone

iPhone uygulaması **sadece Mac'te** derlenebiliyor. Mac olmadan yolu bulut derleme:

1. Kodu bir GitHub deposuna yükle.
2. **Codemagic** (codemagic.io) gibi bir bulut derleme servisine GitHub ile gir ve bu depoyu seç; iOS için derlemesini iste.
3. Uygulamayı gerçek bir iPhone'a yüklemek için ücretli **Apple Developer Program** üyeliği gerekiyor. Üyelikle birlikte uygulamayı **TestFlight** üzerinden kendine ve arkadaşlarına dağıtabilirsin.

Bu adıma geldiğinde haber ver, birlikte ayarlayalım.

---

## Klasörler

```
lib/
  main.dart              uygulamanın başlangıcı
  theme.dart             renkler ve yazı tipleri (asfalt & yol boyası)
  state.dart             ortak durum (sustur, müzik sesi, acil şeridi...)
  demo.dart              örnek kişiler ve konvoy (Ahmet, Filiz, Mert)
  widgets/               ortak parçalar: butonlar, logo, harita, alt butonlar
  screens/               10 ekran
assets/
  fonts/                 Barlow yazı tipleri (açık lisans, OFL.txt)
  sounds/                mola ve acil uyarı sesleri
  icon/                  uygulama simgesi
```

## Sorun olursa

Hata mesajının fotoğrafını çekip bana gönder, birlikte çözelim.
