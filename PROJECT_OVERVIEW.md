# 📱 Attendance App — To'liq Loyiha Hujjati

> **Flutter + AI asosida qurilgan yuzni aniqlash va davomat tizimi**
> 
> Versiya: `1.0.0+1` | SDK: `>=3.4.3 <4.0.0` | Platformalar: Android, iOS

---

## 📋 Mundarija

1. [Loyiha haqida umumiy ma'lumot](#-loyiha-haqida-umumiy-malumot)
2. [Texnologiya steki](#-texnologiya-steki)
3. [Arxitektura](#-arxitektura)
4. [Loyiha fayl tuzilishi](#-loyiha-fayl-tuzilishi)
5. [Foydalanuvchi oqimlari (User Flows)](#-foydalanuvchi-oqimlari)
6. [Ekranlar (Screens)](#-ekranlar-screens)
7. [Servislar (Services)](#-servislar-services)
8. [State Management — BLoC](#-state-management--bloc)
9. [AI / Machine Learning qismi](#-ai--machine-learning-qismi)
10. [API integratsiyasi](#-api-integratsiyasi)
11. [Xavfsizlik mexanizmlari](#-xavfsizlik-mexanizmlari)
12. [Dependency ro'yxati](#-dependency-royxati)
13. [Diagrammalar](#-diagrammalar)

---

## 🎯 Loyiha haqida umumiy ma'lumot

**Attendance App** — bu tashkilot xodimlarining davomat (kelish-ketish) vaqtini **yuzni aniqlash (face recognition)** va **GPS lokatsiya** orqali avtomatik ravishda qayd qiluvchi mobil ilova.

### Asosiy maqsadlar:
- ✅ Xodim haqiqiy shaxs ekanligini **yuzni aniqlash** orqali tasdiqlash
- ✅ Xodim ruxsat etilgan hududda ekanligini **GPS** orqali tekshirish
- ✅ **Liveness detection** — soxta rasm/video bilan aldashni oldini olish
- ✅ Kundalik **check-in / check-out** davomatini serverga yuborish
- ✅ Admin tomonidan foydalanuvchilarni boshqarish (tasdiqlash/rad etish)

### Kimlar uchun:
| Rol | Imkoniyatlar |
|-----|-------------|
| **Xodim** | Ro'yxatdan o'tish, login, check-in/check-out |
| **Admin** | Xodimlarni tasdiqlash/rad etish, kunlik hisobot ko'rish |

---

## 🛠 Texnologiya steki

### Frontend (Mobil ilova)
| Texnologiya | Versiya | Maqsad |
|------------|---------|--------|
| **Flutter** | 3.x | Cross-platform UI framework |
| **Dart** | >=3.4.3 | Dasturlash tili |
| **flutter_bloc** | ^8.1.6 | State management (BLoC pattern) |
| **camera** | ^0.11.1 | Kamera bilan ishlash |
| **google_mlkit_face_detection** | ^0.13.1 | Yuzni aniqlash (Google ML Kit) |
| **tflite_flutter** | ^0.11.0 | TensorFlow Lite — FaceNet modeli |
| **geolocator** | ^12.0.0 | GPS koordinatalar |
| **geocoding** | ^2.2.0 | Koordinatalarni manzilga aylantirish |
| **http** | ^1.2.2 | REST API so'rovlar |
| **shared_preferences** | ^2.2.2 | Token saqlash (lokal) |
| **image** | ^4.1.7 | Rasm formatlash va qayta ishlash |
| **equatable** | ^2.0.5 | BLoC state solishtirish |
| **intl** | ^0.19.0 | Sana/vaqt formatlash |
| **permission_handler** | ^11.3.1 | Ruxsatlarni boshqarish |
| **path_provider** | ^2.1.2 | Qurilma papkalariga kirish |

### Backend (Tashqi server)
| Texnologiya | Maqsad |
|------------|--------|
| **REST API** | Backend xizmatlari |
| **JWT** | Autentifikatsiya tokenlari |
| **Swagger** | API hujjatlari |

### AI / ML
| Model | O'lcham | Maqsad |
|-------|---------|--------|
| **FaceNet** (TFLite) | ~93.9 MB | 512-o'lchamli yuz embeddinglar generatsiyasi |
| **Google ML Kit** | Built-in | Real-time yuz aniqlash, landmarklar, klassifikatsiya |

---

## 🏗 Arxitektura

Loyiha **BLoC (Business Logic Component)** arxitekturasiga asoslangan va quyidagi qatlamlardan iborat:

```
┌─────────────────────────────────────────┐
│              PRESENTATION               │
│  (Screens / Widgets / UI Components)    │
├─────────────────────────────────────────┤
│           STATE MANAGEMENT              │
│         (BLoC / Events / States)        │
├─────────────────────────────────────────┤
│              SERVICES                   │
│  (API, Auth, Face Recognition,          │
│   Location, Liveness Detection)         │
├─────────────────────────────────────────┤
│           EXTERNAL PACKAGES             │
│  (ML Kit, TFLite, Geolocator, HTTP)     │
└─────────────────────────────────────────┘
```

### Arxitektura tamoyillari:
1. **Separation of Concerns** — har bir qatlam alohida vazifani bajaradi
2. **Singleton Pattern** — `FaceRecognitionService` singleton sifatida ishlaydi
3. **Event-Driven** — BLoC orqali eventlar va stateler bilan boshqariladi
4. **Automatic Token Refresh** — 401 holatida avtomatik token yangilash

---

## 📁 Loyiha fayl tuzilishi

```
attendance_app/
├── assets/
│   └── models/
│       └── facenet.tflite              # FaceNet TFLite modeli (~93.9 MB)
│
├── lib/
│   ├── main.dart                       # Ilovaning kirish nuqtasi
│   │
│   ├── generated/
│   │   └── assets.dart                 # Avtomatik generatsiya qilingan asset yo'llari
│   │
│   ├── blocs/
│   │   └── face_scan/
│   │       ├── face_scan_bloc.dart     # Yuz skanerlash biznes logikasi
│   │       ├── face_scan_event.dart    # BLoC eventlari
│   │       └── face_scan_state.dart    # BLoC holatlari
│   │
│   ├── screens/
│   │   ├── login_screen.dart           # Login ekrani
│   │   ├── register_screen.dart        # Ro'yxatdan o'tish ekrani
│   │   ├── home_screen.dart            # Bosh ekran (davomat)
│   │   └── face_scan_screen.dart       # Yuz skanerlash ekrani
│   │
│   └── services/
│       ├── api_service.dart            # REST API xizmati
│       ├── auth_storage.dart           # Token saqlash
│       ├── face_recognition_service.dart # FaceNet yuz tanish xizmati
│       ├── liveness_detection_service.dart # Jonlilik aniqlash
│       └── location_service.dart       # GPS lokatsiya xizmati
│
├── pubspec.yaml                        # Loyiha konfiguratsiyasi
└── API_DOCS.md                         # API hujjatlari
```

---

## 🔄 Foydalanuvchi oqimlari

### 1-oqim: Ro'yxatdan o'tish va tasdiqlash

```mermaid
sequenceDiagram
    participant User as Xodim
    participant App as Mobil Ilova
    participant Server as Backend
    participant Admin as Admin

    User->>App: Ro'yxatdan o'tish formini to'ldirish
    User->>App: Selfie olish (kamera)
    App->>Server: POST /auth/register (multipart/form-data)
    Server-->>App: 201 "registered, waiting for admin approval"
    App-->>User: "Admin tasdiqlashini kuting"
    
    Admin->>Server: POST /admin/approve/:id
    Server-->>Admin: "user approved"
    
    User->>App: Login qilish
    App->>Server: POST /auth/login
    Server-->>App: access_token + refresh_token
    App-->>User: Bosh ekranga yo'naltirish
```

### 2-oqim: Check-in / Check-out jarayoni

```mermaid
sequenceDiagram
    participant User as Xodim
    participant App as Mobil Ilova
    participant GPS as GPS Xizmati
    participant AI as AI/ML Modul
    participant Server as Backend

    User->>App: "Check-in" tugmasini bosish
    App->>GPS: Joriy joylashuvni olish
    GPS-->>App: lat/lng koordinatalar
    App->>App: Masofa hisoblash (Geolocator)
    
    alt Hudud ichida
        App->>App: Yuz skanerlash ekranini ochish
        App->>AI: Profil rasmini serverdan yuklab embedding olish
        
        loop Har bir kamera frame
            App->>AI: ML Kit bilan yuz aniqlash
            AI-->>App: Face landmarklar
            App->>AI: Liveness challenge tekshirish
        end
        
        Note over App,AI: 3 ta random challenge:<br/>Ko'z qisish, Jilmayish,<br/>Bosh chapga/o'ngga,<br/>Yuqoriga qarash
        
        App->>App: Rasm olish (takePicture)
        App->>AI: FaceNet embedding hisoblash
        App->>AI: Cosine similarity solishtirish
        
        alt Yuz mos keldi (>=50%)
            App->>Server: POST /attendance/checkin
            Server-->>App: "checked in" + vaqt
            App-->>User: "Check-in muvaffaqiyatli"
        else Yuz mos kelmadi
            App-->>User: "Yuz mos kelmadi (XX%)"
        end
    else Hudud tashqarida
        App-->>User: "Hududda emassiz (masofa: XXm)"
    end
```

---

## 📱 Ekranlar (Screens)

### 1. `main.dart` — Ilovaning kirish nuqtasi

**Fayl:** [main.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/main.dart)

- `MyApp` — `MaterialApp` bilan Material 3 dizaynni ishga tushiradi
- `_AuthGate` — `SharedPreferences`dan `access_token` tekshiradi:
  - Token **bor** → `HomeScreen` ochiladi
  - Token **yo'q** → `LoginScreen` ochiladi
- Ilovani ishga tushirishda `WidgetsFlutterBinding.ensureInitialized()` chaqiriladi

---

### 2. `LoginScreen` — Kirish ekrani

**Fayl:** [login_screen.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/screens/login_screen.dart)

| Element | Tavsif |
|---------|--------|
| Username input | `TextFormField` + validatsiya |
| Parol input | `TextFormField` + ko'rsatish/yashirish toggle |
| "Kirish" tugmasi | `ApiService.login()` chaqiradi |
| "Ro'yxatdan o'tish" link | `RegisterScreen`ga o'tadi |

**Xato holatlarini boshqarish:**
- `401` → "Username yoki parol noto'g'ri"
- `403` → "Hisob hali admin tomonidan tasdiqlanmagan"
- Boshqa → xato xabarini ko'rsatish

---

### 3. `RegisterScreen` — Ro'yxatdan o'tish ekrani

**Fayl:** [register_screen.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/screens/register_screen.dart)

| Element | Tavsif |
|---------|--------|
| Profil rasmi | Kamera orqali selfie olish (`_PhotoCaptureScreen`) |
| Username | `TextFormField` |
| Parol | `TextFormField` (min 4 belgi) |
| Telefon | `TextFormField` (masalan: +998901234567) |
| Email | `TextFormField` + `@` validatsiya |

**Ichki widget:**
- `_PhotoCaptureScreen` — old kamerani ochadi, rasm oladi, `File` qaytaradi
- `multipart/form-data` formatida serverga yuboriladi

---

### 4. `HomeScreen` — Bosh ekran (Davomat)

**Fayl:** [home_screen.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/screens/home_screen.dart)

**Server so'rovi:** `GET /api/location` — quyidagilarni oladi:
- Foydalanuvchi profil rasmi
- Ruxsat etilgan joy (lat, lng, radius)
- Bugungi check-in/check-out vaqtlari

**UI tarkibi:**
| Widget | Tavsif |
|--------|--------|
| `CircleAvatar` | Profil rasmi (serverdan) |
| `_statusCard` | Bugungi holat (Kelmagan / Kelgan / Ish tugagan) |
| `_locationCard` | Ruxsat etilgan koordinatalar va radius |
| Check-in tugmasi | Yashil, faqat kelmagan bo'lsa aktiv |
| Check-out tugmasi | Sariq, faqat kelgan bo'lsa aktiv |
| Refresh | `RefreshIndicator` + AppBar tugmasi |
| Logout | Token tozalab, `LoginScreen`ga qaytaradi |

**`_startAttendance()` jarayoni:**
1. GPS orqali joriy joyni aniqlash
2. Server bergan `lat/lng` dan masofani hisoblash
3. Masofa > radius → xato dialog ko'rsatish
4. Masofa OK → `FaceScanScreen`ni ochish
5. Scan muvaffaqiyatli → ma'lumotlarni qayta yuklash

**`AttendanceAction` enum:**
```dart
enum AttendanceAction { checkIn, checkOut }
```

---

### 5. `FaceScanScreen` — Yuz skanerlash ekrani

**Fayl:** [face_scan_screen.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/screens/face_scan_screen.dart)

Bu loyihaning eng murakkab ekrani bo'lib, quyidagi komponentlardan iborat:

#### Asosiy tarkib:
| Komponent | Tavsif |
|-----------|--------|
| `FaceScanScreen` | `BlocProvider` orqali `FaceScanBloc` yaratadi |
| `_FaceScanView` | Kamera + UI boshqaruvi |
| `_CameraSection` | Kamera preview + yuz overlay |
| `_FaceMaskPainter` | Yuz atrofida chizilgan ramka (CustomPainter) |
| `_BottomPanel` | Progress bar + instrukttsiya matni |

#### Kamera sozlash:
```dart
ResolutionPreset.high
ImageFormatGroup: Android → yuv420, iOS → bgra8888
lockCaptureOrientation(DeviceOrientation.portraitUp)
```

#### Ishlash tartibi:
1. Kamera ruxsatini olish
2. Old kamerani topib sozlash
3. `ScanStarted` eventini yuborish
4. `startImageStream()` — har bir frame'ni BLoC'ga uzatish
5. Liveness tugaganda → `takePicture()` + `ProbeCaptured` event
6. Natija: `success` → `Navigator.pop(context, true)` | `failed` → xato dialog

#### Mirror (ko'zgu) effekti:
- Old kamera uchun `Transform.scale(scaleX: -1)` qo'llanadi
- ML Kit koordinatalari va overlay ham birga fliplanadi

#### Yuz overlay (`_FaceMaskPainter`):
- Yuz atrofida yashil oval chiziladi
- 4 ta burchakda marker chiziqlar
- `ScanStatus.scanning` → yashil, boshqa → sariq

---

## ⚙️ Servislar (Services)

### 1. `ApiService` — REST API xizmati

**Fayl:** [api_service.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/services/api_service.dart)

| Metod | Endpoint | Tavsif |
|-------|----------|--------|
| `login()` | `POST /auth/login` | Username/parol bilan kirish, tokenlarni saqlash |
| `register()` | `POST /auth/register` | Multipart form-data bilan ro'yxatdan o'tish |
| `getLocation()` | `GET /location` | Profil, lokatsiya, davomat ma'lumotlari |
| `checkIn()` | `POST /attendance/checkin` | Kelganini qayd etish |
| `checkOut()` | `POST /attendance/checkout` | Ketganini qayd etish |
| `resolvePhotoUrl()` | — | Server rasm URL'ini to'liq qilish |
| `downloadBytes()` | — | URL'dan rasm yuklab olish |

#### Avtomatik Token Yangilash:
```dart
_authed(call) async {
  token = getAccessToken();
  res = call(token);
  if (res.statusCode == 401) {
    _refresh();                    // refresh_token bilan yangi access_token olish
    token = getAccessToken();
    res = call(token);             // qayta urinish
  }
}
```

#### Xato boshqarish:
```dart
class ApiException implements Exception {
  final int statusCode;
  final String message;
}
```

---

### 2. `AuthStorage` — Token saqlash

**Fayl:** [auth_storage.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/services/auth_storage.dart)

`SharedPreferences` yordamida JWT tokenlarni lokal saqlash:

| Metod | Tavsif |
|-------|--------|
| `saveTokens()` | access_token + refresh_token saqlash |
| `saveAccessToken()` | Faqat access_token yangilash |
| `getAccessToken()` | access_token olish |
| `getRefreshToken()` | refresh_token olish |
| `clear()` | Barcha tokenlarni o'chirish (logout) |

---

### 3. `FaceRecognitionService` — Yuz tanish xizmati

**Fayl:** [face_recognition_service.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/services/face_recognition_service.dart)

Bu loyihaning **eng katta va murakkab servisi** (854 qator). Singleton pattern bilan ishlaydi.

#### Asosiy vazifalar:

| Funktsiya | Tavsif |
|-----------|--------|
| **Model yuklash** | FaceNet TFLite modelini asset'dan yuklash |
| **Embedding olish** | Kamera rasmidan 512-o'lchamli vektor generatsiya qilish |
| **Yuz solishtirish** | Cosine similarity orqali ikki yuzni solishtirish |
| **Fallback** | Model ishlamasa geometrik solishtirish |

#### FaceNet modeli:
```
Input:  [1, 160, 160, 3]   →  160x160 RGB rasm, [-1, 1] normalizatsiya
Output: [1, 512]            →  512-o'lchamli embedding vektor
```

#### Rasm qayta ishlash jarayoni:
```
CameraImage → YUV420/BGRA konversiya → RGB Image
    → Front kamera: horizontal flip
    → Yuz crop (20% padding)
    → 160x160 resize (cubic interpolation)
    → [-1, 1] normalizatsiya
    → TFLite inference
    → L2 normalizatsiya
    → 512-dim embedding
```

#### Solishtirish:
```dart
// Cosine Similarity
similarity = dotProduct(emb1, emb2) / (norm(emb1) * norm(emb2))

// Match threshold: 0.94 (default), Bloc'da 0.5 ishlatiladi
```

#### Geometrik fallback (TFLite ishlamasa):
Model yuklanmagan holatda, yuzning geometrik xususiyatlari solishtiriladi:
- **O'lcham** o'xshashligi (40% vazn) — aspect ratio + area
- **Pozitsiya** o'xshashligi (35% vazn) — gorizontal/vertikal masofa
- **Burchak** o'xshashligi (25% vazn) — boshning Y va Z burchaklari

---

### 4. `LivenessDetectionService` — Jonlilik aniqlash

**Fayl:** [liveness_detection_service.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/services/liveness_detection_service.dart)

Soxta rasm/video bilan aldashni oldini olish uchun **3 ta tasodifiy challenge** beradi.

#### Challengelar:
| Challenge | Tekshirish usuli | Threshold |
|-----------|-----------------|-----------|
| `blink` | Ko'z ochiq → yopiq → ochiq tsikli | open > 0.6, closed < 0.25 |
| `smile` | Tabassum ehtimolligi | > 0.35 |
| `turnLeft` | Boshning Y burchagi | > 18° |
| `turnRight` | Boshning Y burchagi | < -18° |
| `lookUp` | Boshning X burchagi | > 12° |

#### Ishlash jarayoni:
```
Sessiya boshlanishi:
  5 ta challenge'dan 3 tasi tasodifiy tanlanadi
  ↓
Har bir kamera frame'da:
  ML Kit → Face → update(face)
  ↓
  Hozirgi challenge bajarildi? → keyingiga o'tish
  ↓
  3/3 bajarildi → isCompleted = true
```

#### Ko'rsatmalar (o'zbekcha):
```
"Ko'zingizni qisib oching"
"Jilmayib qo'ying"
"Boshingizni chapga buring"
"Boshingizni o'ngga buring"
"Yuqoriga qarang"
```

---

### 5. `LocationService` — GPS lokatsiya xizmati

**Fayl:** [location_service.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/services/location_service.dart)

| Metod | Tavsif |
|-------|--------|
| `getCurrentPosition()` | GPS ruxsatini tekshirish va joriy koordinatalarni olish |
| `getAddressFromCoordinates()` | Koordinatalardan manzil olish (geocoding) |
| `getDetailedAddressComponents()` | Batafsil manzil qismlari (uy, ko'cha, tuman, shahar) |

#### Ruxsat tekshirish jarayoni:
```
Lokatsiya xizmati yoniqmi? → Ruxsat berilganmi? → So'rash → Koordinatalar olish
```

---

## 🧊 State Management — BLoC

### `FaceScanBloc`

**Fayl:** [face_scan_bloc.dart](file:///Users/ikpydev/StudioProjects/attendance_app/lib/blocs/face_scan/face_scan_bloc.dart)

#### Eventlar (`FaceScanEvent`):

| Event | Tavsif |
|-------|--------|
| `ScanStarted` | Skanerlash boshlanishi (reference URL, action, kamera info) |
| `FrameAvailable` | Yangi kamera frame'i keldi |
| `ProbeCaptured` | Rasm olinib, solishtirish kerak |
| `ScanReset` | Qayta boshlash |

#### Holatlar (`ScanStatus` enum):

```mermaid
stateDiagram-v2
    [*] --> initializing
    initializing --> scanning : ScanStarted
    scanning --> capturing : Liveness 3/3 ✓
    capturing --> comparing : ProbeCaptured
    comparing --> submitting : Yuz mos keldi
    comparing --> failed : Yuz mos kelmadi
    submitting --> success : API OK
    submitting --> failed : API xato
    failed --> scanning : ScanReset
    scanning --> scanning : FrameAvailable (loop)
```

#### `FaceScanState` maydonlari:

| Maydon | Turi | Tavsif |
|--------|------|--------|
| `status` | `ScanStatus` | Hozirgi holat |
| `instruction` | `String` | Foydalanuvchiga ko'rsatma |
| `progress` | `double` | 0.0 — 1.0 progress |
| `faceBox` | `Rect?` | Yuz joylashuvi (overlay uchun) |
| `imageSize` | `Size?` | Rasm o'lchami |
| `sensorOrientation` | `int` | Kamera sensor burchagi |
| `isFrontCamera` | `bool` | Old kamerami? |
| `referenceReady` | `bool` | Reference embedding tayyormi? |
| `errorMessage` | `String?` | Xato xabari |
| `similarity` | `double?` | Yuz o'xshashlik foizi |
| `frameCount` | `int` | Ishlov berilgan frame soni |
| `facesSeen` | `int` | Topilgan yuz soni |

#### BLoC ichki jarayoni:

**`_onStarted` → Reference yuklash:**
```
1. Liveness reset
2. FaceNet initialize
3. Fon threadda: reference rasm → downloadBytes → processImageFile → embedding
```

**`_onFrame` → Har bir frame:**
```
1. ML Kit bilan yuz aniqlash
2. Eng katta yuzni tanlash
3. Liveness challenge update
4. FaceBox emit (overlay uchun)
5. 3/3 → capturing holatiga o'tish
```

**`_onProbe` → Solishtirish:**
```
1. Reference embedding kutish (max 10 sek)
2. Probe rasm → FaceNet embedding
3. Cosine similarity hisoblash
4. >= 0.5 → API chaqirish (checkin/checkout)
5. < 0.5 → "Yuz mos kelmadi"
```

---

## 🤖 AI / Machine Learning qismi

### Ishlatiladigan modellar:

#### 1. Google ML Kit Face Detection
- **Vazifa:** Real-time yuzni aniqlash
- **Rejim:** `FaceDetectorMode.accurate`
- **Imkoniyatlari:**
  - Yuz chegaralari (`boundingBox`)
  - Ko'z ochiqlik ehtimolligi (`leftEyeOpenProbability`, `rightEyeOpenProbability`)
  - Tabassum ehtimolligi (`smilingProbability`)
  - Bosh burchaklari (`headEulerAngleX`, `headEulerAngleY`, `headEulerAngleZ`)
  - Konturlar va landmarklar

#### 2. FaceNet (TensorFlow Lite)
- **Fayl:** `assets/models/facenet.tflite` (93.9 MB)
- **Vazifa:** Yuz embeddinglar generatsiyasi
- **Input:** `[1, 160, 160, 3]` — 160x160 RGB, [-1, 1] normalizatsiyalangan
- **Output:** `[1, 512]` — 512-o'lchamli yuz identifikatsiya vektori
- **Solishtirish:** Cosine similarity
- **Threshold:** Bloc'da `0.5` (50% o'xshashlik)

### ML Pipeline:

```
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│  Camera      │    │  ML Kit      │    │  FaceNet     │
│  Frame       │───▶│  Face        │───▶│  Embedding   │
│  (YUV/BGRA)  │    │  Detection   │    │  (512-dim)   │
└──────────────┘    └──────────────┘    └──────────────┘
                                              │
                    ┌──────────────┐           │
                    │  Reference   │           │
                    │  Embedding   │◀──────────┤
                    │  (Server     │           │
                    │   rasmdan)   │    ┌──────▼──────┐
                    └──────┬───────┘    │  Cosine     │
                           │           │  Similarity  │
                           └──────────▶│  Compare    │
                                       └──────┬──────┘
                                              │
                                    ┌─────────▼─────────┐
                                    │  Match? (≥50%)    │
                                    │  ✓ → Check-in/out │
                                    │  ✗ → Xato         │
                                    └───────────────────┘
```

---

## 🌐 API integratsiyasi

### Base URL konfiguratsiyasi:
```dart
static const String baseUrl = 'https://legged-banker-showplace.ngrok-free.dev';
static const String apiPrefix = '/api';
```

### Endpointlar:

#### Autentifikatsiya
| Metod | Endpoint | Tavsif |
|-------|----------|--------|
| `POST` | `/api/auth/register` | Ro'yxatdan o'tish (multipart) |
| `POST` | `/api/auth/login` | Kirish (JSON) |
| `POST` | `/api/auth/refresh` | Token yangilash |

#### Davomat
| Metod | Endpoint | Tavsif |
|-------|----------|--------|
| `GET` | `/api/location` | Lokatsiya + profil + davomat |
| `POST` | `/api/attendance/checkin` | Check-in |
| `POST` | `/api/attendance/checkout` | Check-out |

#### Admin
| Metod | Endpoint | Tavsif |
|-------|----------|--------|
| `GET` | `/api/admin/users?status=` | Foydalanuvchilar ro'yxati |
| `POST` | `/api/admin/approve/:id` | Tasdiqlash |
| `POST` | `/api/admin/reject/:id` | Rad etish |
| `GET` | `/api/attendance/daily?date=` | Kunlik hisobot |

### Token lifecycle:
```
access_token:  15 daqiqa amal qiladi
refresh_token: 7 kun amal qiladi

401 → refresh → yangi access_token
refresh ham 401 → login sahifasiga qaytarish
```

---

## 🔒 Xavfsizlik mexanizmlari

| Mexanizm | Tavsif |
|----------|--------|
| **JWT Bearer Token** | Har bir so'rovda `Authorization: Bearer <token>` header |
| **Avtomatik Refresh** | 401 holatida bir marta token yangilash |
| **Liveness Detection** | 3 ta tasodifiy challenge — soxta rasm/video oldini olish |
| **Face Verification** | Profil rasmiga qarshi yuzni solishtirish |
| **GPS Geofencing** | Faqat ruxsat etilgan hududdan check-in/out |
| **Admin Approval** | Yangi foydalanuvchilar admin tasdiqlashini kutadi |
| **Secure Token Storage** | `SharedPreferences` da tokenlarni saqlash |
| **Camera Permission** | Foydalanuvchi ruxsatisiz kamera ishlamaydi |

---

## 📦 Dependency ro'yxati

### Production dependencies:

| Package | Versiya | Kategoriya |
|---------|---------|------------|
| `flutter` | SDK | Framework |
| `cupertino_icons` | ^1.0.6 | UI |
| `geolocator` | ^12.0.0 | GPS |
| `geocoding` | ^2.2.0 | Geocoding |
| `camera` | ^0.11.1 | Kamera |
| `google_mlkit_face_detection` | ^0.13.1 | AI |
| `intl` | ^0.19.0 | Formatlash |
| `permission_handler` | ^11.3.1 | Ruxsatlar |
| `shared_preferences` | ^2.2.2 | Lokal saqlash |
| `tflite_flutter` | ^0.11.0 | AI |
| `image` | ^4.1.7 | Rasm qayta ishlash |
| `path_provider` | ^2.1.2 | Fayl tizimi |
| `http` | ^1.2.2 | Tarmoq |
| `flutter_bloc` | ^8.1.6 | State management |
| `equatable` | ^2.0.5 | Utility |

### Dev dependencies:
| Package | Versiya |
|---------|---------|
| `flutter_test` | SDK |
| `flutter_lints` | ^3.0.0 |

---

## 📊 Diagrammalar

### Umumiy tizim arxitekturasi:

```mermaid
graph TB
    subgraph "Mobil Ilova (Flutter)"
        A[main.dart<br/>AuthGate] --> B[LoginScreen]
        A --> C[HomeScreen]
        B --> D[RegisterScreen]
        C --> E[FaceScanScreen]
        
        E --> F[FaceScanBloc]
        F --> G[FaceRecognitionService]
        F --> H[LivenessDetectionService]
        
        G --> I["FaceNet TFLite<br/>(93.9 MB)"]
        G --> J["ML Kit<br/>Face Detection"]
        H --> J
        
        C --> K[LocationService]
        K --> L["Geolocator<br/>(GPS)"]
    end
    
    subgraph "Backend Server"
        M[REST API]
        N[JWT Auth]
        O[Database]
        P[File Storage]
    end
    
    C <-->|HTTP| M
    B <-->|HTTP| M
    D <-->|HTTP| M
    E <-->|HTTP| M
    M --> N
    M --> O
    M --> P
```

### Kamera rasm qayta ishlash pipeline:

```mermaid
graph LR
    A["CameraImage<br/>(YUV420/BGRA)"] --> B["RGB Konversiya"]
    B --> C{"Old kamera?"}
    C -->|Ha| D["Horizontal Flip"]
    C -->|Yo'q| E["O'zgartirmay"]
    D --> F["Yuz Crop<br/>(+20% padding)"]
    E --> F
    F --> G["160x160<br/>Resize"]
    G --> H["[-1,1]<br/>Normalizatsiya"]
    H --> I["FaceNet<br/>Inference"]
    I --> J["L2<br/>Normalizatsiya"]
    J --> K["512-dim<br/>Embedding"]
```

---

## 📝 Qo'shimcha eslatmalar

### Loyihaning kuchli tomonlari:
- ✅ **On-device AI** — yuz tanish qurilmada ishlaydi, serverga rasm yuborilmaydi
- ✅ **Liveness detection** — 3 ta tasodifiy challenge bilan soxta oldini olish
- ✅ **Avtomatik token yangilash** — foydalanuvchi uzilishsiz ishlaydi
- ✅ **Geofencing** — GPS tekshirish bilan faqat ruxsat etilgan hududdan davomat
- ✅ **BLoC pattern** — toza arxitektura, test qilish oson

### Yaxshilash mumkin bo'lgan joylar:
- ⚠️ Token saqlash `SharedPreferences`da — `flutter_secure_storage` yaxshiroq
- ⚠️ FaceNet modeli 93.9 MB — MobileFaceNet (<5 MB) ga o'tish mumkin
- ⚠️ Geofencing radius `50000` m (50 km) qattiq kodlangan — serverdan kelgan `radius_meters` ishlatilishi kerak
- ⚠️ Solishtirish threshold `0.5` — ishlab chiqarish uchun `0.7-0.8` tavsiya etiladi
- ⚠️ Admin paneli mobil ilovada yo'q — alohida web/mobil panel kerak

---

> 📅 **Hujjat yaratilgan sana:** 2026-06-12
> 
> **Muallif:** AI Assistant tahlili asosida
