# Botanika Proje Planı ve Durum Özeti (Project Plan & Status)

Bu dosya, Botanika projesini devralacak veya projeye katkıda bulunacak bir sonraki yapay zeka ajanı (AI Agent) veya geliştirici için hazırlanmıştır. Projenin mevcut durumunu, kullanılan teknolojileri, klasör yapısını ve yapılması gereken/planlanan işleri özetler.

## 1. Proje Özeti (Project Overview)
**Botanika**, kullanıcıların gerçek bitkileri tarayarak (kamera ile) tanımladığı ve bu bitkileri dijital evcil hayvanlar (digital pets) olarak yetiştirdikleri mobil bir uygulamadır. 

### Temel Özellikler (Core Features)
- Kamera ile bitki tanıma (Plant.id üzerinden).
- 3D modellerle bitki sergileme (Spline ve GLB viewer).
- Senaryo bazlı oyunlaştırma ve dijital evcil hayvan dinamikleri.
- Kullanıcı yetkilendirmesi (Firebase ve Guest/Anonim giriş).

## 2. Teknoloji Yığını (Tech Stack)
- **Framework:** Flutter (SDK: ^3.8.1)
- **State Management:** Riverpod (`flutter_riverpod: ^2.6.1`)
- **Backend Services:** Firebase (Core, Auth, Firestore, Storage, Crashlytics, Messaging)
- **Cloud Functions:** Firebase Functions (Node.js) - Plant.id API proxy için kullanılıyor.
- **Alternatif/Ekstra Backend:** Supabase (Service dosyası mevcut, kısmi kullanım veya geçiş planlanmış olabilir).
- **3D & Medya:** 
  - `webview_flutter` (Spline embed için)
  - `model_viewer_plus` (Dinamik GLB modelleri için)
  - `image_picker` ve `flutter_image_compress` (Kamera kullanımı ve optimizasyon)
- **Ağ İstekleri:** Dio (`dio: ^5.7.0`)
- **Loglama & Debug:** Talker (`talker_flutter`, `talker_dio_logger`)
- **Lokal Depolama:** SharedPreferences (`shared_preferences`)

## 3. Mimari ve Klasör Yapısı (Architecture & Directory Structure)
Proje, özellik odaklı (feature-first) bir yapıda kurgulanmıştır.

- **`lib/core/`**: Uygulamanın temel yapıtaşları. Tema (`app_theme.dart`), Routing (`app_router.dart`), sabitler, loglama (`app_logger.dart`) ve API istemcisi (`api_client.dart`). Uygulama `AppRouter.login` ile başlar.
- **`lib/features/`**: Kullanıcıya sunulan ana özellikler.
  - `auth`: Giriş ve kayıt işlemleri.
  - `greenhouse`: Kullanıcının dijital bitkilerini (pets) sergilediği sera veya ana sayfa.
  - `onboarding`: İlk karşılama ve bitki tarama (scan) süreci.
  - `scenarios`: Bitkilerin büyüme evreleri veya özel hikaye senaryoları.
- **`lib/services/`**: İş mantığı (Business Logic) ve dış API entegrasyonları.
  - `firebase_auth_service.dart`, `guest_auth_service.dart`: Yetkilendirme işlemleri.
  - `plant_id_service.dart`: Bitki tanıma servisi (Cloud Function üzerinden proxy).
  - `plant_repository.dart`, `plant_service.dart`: Bitki verileri CRUD.
  - `generative_3d_service.dart`: AI/Generative 3D modelleme servisi.
  - `scenario_service.dart`, `local_scenario_service.dart`: Hikaye ve senaryo yönetimi.
  - `archetype_mapper.dart`: Taranan bitkilerin özelliklerine göre (type vs.) bir dijital evcil hayvan sınıfına (archetype) dönüştürülmesi.
- **`functions/`**: Firebase Cloud Functions kodları. `index.js` içerisinde güvenli istek yapabilmek için Plant.id Proxy servisi bulunur. API Security sağlanmıştır.

## 4. Tamamlanan Adımlar (What has been done)
- [x] Temel proje kurulumu ve klasör yapısı (Riverpod + Feature-first).
- [x] Firebase entegrasyonları (`main.dart` üzerinde başlatılıyor).
- [x] Plant.id API'si entegrasyonu (Client'tan gizlenerek Firebase Cloud Functions üzerinden güvenli bir proxy oluşturulmuş).
- [x] Çekirdek servisler (`auth`, `local_storage`, `plant_id`) yazılmış ve Firebase/Anonim giriş desteklenmiş.
- [x] 3D Model entegrasyon araçları (`webview_flutter`, `model_viewer_plus`) projeye entegre edilmiş.

## 5. Sonraki Adımlar ve Yapılacaklar (Next Steps / To-Do)
Agent projeyi devraldığında sırasıyla aşağıdaki konulara odaklanmalıdır:

1. **Eksik Özelliklerin Tamamlanması (Feature Completion)**
   - `features/greenhouse`, `features/onboarding` ve `features/scenarios` altındaki UI ve Riverpod Controller (Notifier) sınıflarının geliştirilmesi veya eksiklerinin tamamlanması.
   - `generative_3d_service.dart` üzerinden üretilen GLB / Spline varlıklarının arayüze bağlanması.
   
2. **Supabase / Firebase İkilemini Netleştirme**
   - Projede Firebase servisleriyle beraber `supabase_service.dart` dosyası mevcut. Veri tabanı ve auth için hangi servisin kullanıldığının/kullanılacağının kesinleştirilmesi ve gereksiz olanın temizlenmesi.

3. **Archetype ve Pet Mantığının Oyunlaştırılması (Gamification)**
   - `archetype_mapper.dart` ile belirlenen özelliklerin kullanıcının serasında (Greenhouse) görselleştirilmesi ve bitki bakım döngüsünün test edilmesi.

4. **UI/UX ve Log Analizi**
   - Kullanıcı deneyiminin test edilmesi.
   - `talker` loglarının incelenerek network (Dio) hatalarının yakalanıp arayüzde gösterilmesi.
   - Yazılmış olan çekirdek servisler için entegrasyon ve unit testlerin yazılması (mevcut `test` klasörüne eklemeler yapılması).

---
**Öneri (AI Agent için):** Geliştirmeye başlamadan önce `.env` dosyasının oluşturulduğundan (bkz. `README.md`) ve Firebase backend proxy fonksiyonunun aktif olduğundan emin olun.
